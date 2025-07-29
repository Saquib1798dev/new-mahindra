require 'uri'
require 'json'
require 'net/http'
require 'open-uri'
require 'base64'

class IlsFreightinwardIntegration
  attr_accessor :sap_params

  def sap_params
    return @sap_params if @sap_params
      begin
        _params = YAML.load_file('app/custom_extensions/ils_integration_params.yml')
      rescue
        puts("##########IlsFreightinwardIntegration: Unable to load ILS sap integration config (SAP PARAMS)")
        Rails.logger.info("##########IlsFreightinwardIntegration: Unable to load ILS sap integration (SAP-PARAMS) config")
        _params = Hash.new
      end
    @sap_params = _params
  end
  
	def submit_invoice_to_ils(event)
		Rails.logger.info("IlsFreightinwardIntegration: Inside submit_invoice_to_ils")
    begin
      Rails.logger.info "IlsFreightinwardIntegration: event_type: #{event.event_type}"
      event = event.presence
      invoice = event&.eventable
      request_json = generate_invoice_json(invoice)
      Rails.logger.info "IlsFreightinwardIntegration: request_json result: #{request_json || "{}"}"
    end
	end

private

  def generate_invoice_json(invoice)
    lrs = invoice&.transport_orders || []

    records = lrs.map do |lr|
      {
        "LR_Number" => lr&.number,
        "Dispatch_Consignment_No" => fetch_trip_sheet_number(invoice,lr), ## Need to discuss with Varghese
        "Consignee_Code" => lr&.consignee_company&.code,
        "Vendor_Invoice_Number" => lr&.invoice&.vendor_invoice_number,
        "Invoice_Date" => lr&.invoice.invoice_date&.strftime("%Y-%m-%d"),

        "Total_Recievable" => lr&.invoice&.total_invoice_amount.to_s,
        "Freight_Charge" => lr&.invoice&.freight_charge,
        "Tax_Amount" => lr&.service_tax.to_f,

        "Misellaneous_Charge" => lr&.invoice.charges["miscellaneous_charge"]&.dig(:amount) || 0,
        "Detention_Charge" => lr&.invoice.charges["detention_charge"]&.dig(:amount) || 0,
        "Loading_charge" => lr&.invoice.charges["loading_charge"]&.dig(:amount) || 0,

        "Attachment1" => convert_pdf_to_base64(invoice_attachment(lr)),
        "Attachment2" => convert_pdf_to_base64(pod_attachment(lr))
      }
    end
    {
      "root" => {
        "records" => records
      }
    }
  end

  def fetch_trip_sheet_number(invoice,lr)
    if invoice&.transport_orders.count == 1
      Rails.logger.info("IlsFreightinwardIntegration: Inside single trip for one invoice")
      return ""
    else
      Rails.logger.info("IlsFreightinwardIntegration: Inside multiple trip for one invoice")
      return lr&.manifests&.last&.number
    end
  end

  def invoice_attachment(lr)
    begin
      attachment = lr&.invoice&.attachments&.where(attachable_type: "Invoice")&.last
      return unless attachment&.document&.path

      # full_url = "#{request&.base_url}#{attachment&.document&.path}"
      actual_file_path = Rails.root.join("public/system", attachment.document.path.gsub(%r{^.*attachments}, "attachments"))
      Rails.logger.info("IlsFreightinwardIntegration: Invoice attachment URL: #{actual_file_path}")

      return actual_file_path if File.exist?(actual_file_path)
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error fetching invoice attachment: #{e.message}")
      return nil
    end
  end

  def pod_attachment(lr)
    begin
      attachment = lr&.attachments&.where(document_type: "EPOD")&.last
      return unless attachment&.document&.path

      actual_file_path = Rails.root.join("public/system", attachment.document.path.gsub(%r{^.*attachments}, "attachments"))
      Rails.logger.info("IlsFreightinwardIntegration: POD attachment path: #{actual_file_path}")

      return actual_file_path if File.exist?(actual_file_path)
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error fetching POD attachment: #{e.message}")
      return nil
    end
  end

  def convert_pdf_to_base64(url)
    begin
      return nil if url.blank?
      file_content = open(url).read
      base64_encoded = Base64.strict_encode64(file_content)
      Rails.logger.info("IlsFreightinwardIntegration: Base64 PDF size: #{base64_encoded.bytesize} bytes")
      base64_encoded
    rescue OpenURI::HTTPError => e
      Rails.logger.error("IlsFreightinwardIntegration: HTTP error while downloading PDF: #{e.message}")
      nil
    rescue => e
      Rails.logger.error("IlsFreightinwardIntegration: Error converting PDF to Base64: #{e.message}")
      nil
    end
  end

  def send_request_to_sap(ils_request_json, type)
    sap_url = URI.parse(sap_params[:ils][type.to_sym])
    username = sap_params[:ils][:sap_user_name]
    password = sap_params[:ils][:sap_password]
    http_sap = Net::HTTP.new(sap_url.host, sap_url.port)
    http_sap.use_ssl = true
    http_sap.read_timeout = 10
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
end