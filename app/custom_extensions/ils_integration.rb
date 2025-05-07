require 'uri'
require 'json'
require 'net/http'
require 'open-uri'

class IlsIntegration
  attr_accessor :sap_params

  def sap_params
    return @sap_params if @sap_params
      begin
        _params = YAML.load_file('app/custom_extensions/ils_integration_params.yml')
      rescue
        puts("########## Unable to load ILS sap integration config (SAP PARAMS)")
        Rails.logger.info("########## Unable to load ILS sap integration (SAP-PARAMS) config")
        _params = Hash.new
      end
    @sap_params = _params
  end

  def trigger_ils_api(event)
    Rails.logger.info ("ILS inside trigger_ils_api")
    begin
      Rails.logger.info "ILS: event: #{event.event_type}"
      event = event.presence
      trip = event&.eventable
      trip_json_response = TranstechHelper.convert_xml_to_json(Manifest.new.ils_details2_xml(trip))
      Rails.logger.info "ILS: trip_json_response result: #{trip_json_response || "{}"}"
      if trip_json_response&.present?
        response_hash = JSON.parse(trip_json_response)
        if verify_asn_before_push_to_sap(response_hash)
          Rails.logger.error "ILS: verify ASN loop"
          type = response_hash.key?("trip") ? "trip_sap_url" : "lr_sap_url"
          Rails.logger.info "ILS: trip or lr url: #{type.inspect} "
          sap_response = send_request_to_sap(trip_json_response || "{}", type)
          handle_sap_response(sap_response)
        else
          Rails.logger.info "ILS: ASN verification failed. Not pushing to SAP."
        end
      else
        Rails.logger.error "ILS: Error getting ILS JSON response. Details: #{trip_json_response}"
      end
    rescue StandardError => e
      Rails.logger.error "ILS: An unexpected error occurred: #{e.message}"
    end
  end

  private

  def get_trip_json_response(trip, api_key)
    url = URI.parse("#{sap_params[:ils][:trip_json_url]}/integration/trips/#{trip.id}/get_ils_json.json")
    http = Net::HTTP.start(url.host, url.port)
    request = Net::HTTP::Get.new(url)
    request["Accept"] = "application/json"
    request["X-ShipX-API-Key"] = api_key
    http.read_timeout = 100
    http.request(request)
  end

  def send_request_to_sap(ils_request_json, type)
    sap_url = URI.parse(sap_params[:ils][type.to_sym])
    username = sap_params[:ils][:sap_user_name]
    password = sap_params[:ils][:sap_password]
    http_sap = Net::HTTP.new(sap_url.host, sap_url.port)
    http_sap.use_ssl = true
    http_sap.read_timeout = 100
    request_sap = Net::HTTP::Post.new(sap_url)
    request_sap.basic_auth(username, password)
    request_sap.body = ils_request_json
    Rails.logger.info "ILS: Request body to SAP : #{request_sap.body.inspect}"
    http_sap.request(request_sap)
  end

  def handle_sap_response(response)
    parsed_sap_response = JSON.parse(response&.body || "{}")
    Rails.logger.info "ILS: SAP API Response: #{parsed_sap_response.inspect}"
    if response.is_a?(Net::HTTPSuccess) || response.code == "200"
      handle_successful_sap_response(parsed_sap_response)
    else
      send_error_email(parsed_sap_response)
      Rails.logger.error "ILS: Error making request to SAP API. Details: #{response&.body}"
    end
  end

  def handle_successful_sap_response(parsed_sap_response)
    response_type = parsed_sap_response.dig("EX_RETURN", "item", "TYPE")
    Rails.logger.info "ILS: SAP API Response response type: #{response_type}"
    if response_type == "S" or response_type =="s"
      Rails.logger.info "ILS: Success response from SAP API #{response_type}"
    else
      Rails.logger.error "ILS: Error making request to SAP API #{response_type}"
      Rails.logger.error "ILS: Details: #{parsed_sap_response}"
      send_error_email(parsed_sap_response)
    end
  end

  def send_error_email(response_body)
    users = sap_params[:ils][:email_ids]
    Rails.logger.error "ILS: email ids: #{users}"
    if SidekiqWorker.is_worker_active?(IlsAttachmentsEmailWorker)
      Rails.logger.info("IlsIntegration-custom_extensions-send_error_email---IlsAttachmentsEmailWorker---")
      IlsAttachmentsEmailWorker.perform_async(users, response_body)
    else
      Rails.logger.info("IlsIntegration-custom_extensions-send_error_email---delayed-job---")
      NotificationMailer.delay.ils_attachments_email(users, response_body)
    end
    Rails.logger.error "ILS: Sending error email with response: #{response_body}"
  end

  def verify_asn_before_push_to_sap(response_hash)
    if response_hash["lr"].present?
      @numbers = response_hash["lr"]["consignment_invoice"].map {|i| i["delivery_order_number"]}
      Rails.logger.error "ILS: verify ASN for LR: #{@numbers}"
    else
      @numbers = response_hash["trip"]["lrs"].map {|lr| lr["consignment_invoice"].map {|i| i["delivery_order_number"] }}
      @numbers = @numbers.try(:flatten)
      Rails.logger.error "ILS: verify ASN for Trip: #{@numbers}"
    end
    Rails.logger.error "ILS: #{@numbers.inspect}"
    return @numbers.any? && @numbers.all? { |number| number.to_s.start_with?('8') }
  end
end