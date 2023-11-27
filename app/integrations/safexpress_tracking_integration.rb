class SafexpressTrackingIntegration < ServiceProviderTrackingIntegration
  URL = 'https://webs.safexpress.com:8443/SafexWaybillTracking/webresources/tracking/all'

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :safexpress) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Safexpress") unless @url.present?
      @url.presence || SafexpressTrackingIntegration::URL
    end

    def map_status_type(status_type)
      status_type = status_type.to_s.upcase
      case
      when status_type.include?('GENERATED')
        Event::IN_TRANSIT
      when status_type.include?('UNDELIVERED')
        Event::IN_TRANSIT
      when status_type.include?('IN-TRANSIT')
        Event::IN_TRANSIT
      when status_type.include?('GATEPASS CREATED')
        Event::IN_TRANSIT
      when status_type.include?('OUT FOR DELIVERY')
        Event::IN_TRANSIT
      when status_type.include?('DELIVERED')
        Event::DELIVERED
      end
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id])
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def can_track_manually?
      @auto_track_manually ||= auto_track_params[:auto_track_manually].presence || false
    end

    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end

    def token_generation_url
      @token_url ||= auto_track_params[:token_generation_url] 
      Rails.logger.warn("safexpress: No url specified for token generation") unless @token_url.present?
      @token_url
    end
    
    def epod_url
      @pod_url ||= auto_track_params[:pod_image_url]
      Rails.logger.warn("safexpress: No url specified for epod") unless @pod_url.present?
      @pod_url
    end

    def x_api_key
      @api_key ||= auto_track_params[:api_key]
      Rails.logger.warn("safexpress: x-api-key specified for epod") unless @api_key.present?
      @api_key
    end

    def identifier
      @identifier ||= auto_track_params[:identifier]
      Rails.logger.warn("safexpress: No identifier specified for epod") unless @identifier.present?
      @identifier
    end

    def authorization
      @username ||= auto_track_params[:user_name]
      @password ||= auto_track_params[:password]
      Rails.logger.warn("safexpress: No identifier specified for epod") unless @username.present? || @password.present?
      message = @username + ":" + @password
      auth = "Basic " + Base64.strict_encode64(message)
      auth
    end

   def expires_in
     @expires_in ||= auto_track_params[:token_expires_in]
   end

  end


  def initialize(company)
    @company = company
  end

  def access_token(company_id)
    ActiveRecord::Base.cache_read('safexpress_epod_access_token', company_id) || get_token(company_id)
  end

  def get_pod_image(lr)
    number = lr.secondary_transport_order.number if lr.secondary_transport_order&.service_provider&.tracking_integration_impl == SafexpressTrackingIntegration
    number = lr.number if number.blank?

    begin
      uri = SafexpressTrackingIntegration.epod_url+number
      header = {} 
      header["Content-Type"] = "application/json"
      header["Authorization"] = access_token(lr.try(:shipx_customer_id))
      header["x-api-key"] = SafexpressTrackingIntegration.x_api_key
      header["identifier"] = SafexpressTrackingIntegration.identifier
      response = HttpSender.new(uri).get(header)
      res = JSON.parse(response.body) if response.code == "200"
      image = res['data']['base64String'] if res.present?
      process_pod_image(lr, image)
    rescue => e
      raise ShipxException.new("Error while processing pod image #{e.message}", self)
    end

  end    

  def get_token(company_id)
    uri = SafexpressTrackingIntegration.token_generation_url

    headers = {}  
    headers["Authorization"] = SafexpressTrackingIntegration.authorization

    data = URI.encode_www_form([["scope", "server/waybillapps"], ["grant_type", "client_credentials"]])
    response = HttpSender.new(uri).post_urlencoded(data, headers)

    res = JSON.parse(response.body) if response.code == "200"
    token = res['access_token'] if res.present?
    ActiveRecord::Base.cache_write(SafexpressTrackingIntegration.expires_in, 'safexpress_epod_access_token', company_id, token)
    token
  end

  def process_pod_image(lr, data)
    image_data = Base64.decode64(data)
    pod_file = File.new(File.join(Dir.tmpdir, lr.number + '.tif'), 'wb')
    pod_file.write(image_data)
    lr.attachments.create!(document: pod_file, document_type: 'EPOD', creator: self.class.user, created_at: Time.current)
    lr.record_pod_event!(lr.serving_facility_at_destination, self.class.user.try(:id), Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
    File.unlink(pod_file)
  end


  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr
      number = lr.secondary_transport_order.number if lr.secondary_transport_order&.service_provider&.tracking_integration_impl == SafexpressTrackingIntegration
      number = lr.number if number.blank?
      doc = get_document(number)

      raise ShipxException.new("Blank response for #{lr.number}", self) if doc.blank?
      raise Shipx::AutotrackFailure, "Lr No. #{lr.number} is not valid" if doc['shipment'].blank?

      @expected_delivery_date = doc['shipment']['expectedDeliveryDate']
      @receiver = doc['shipment']['toAttention']
      @status = doc['shipment']['status']
      @notes = doc['shipment']['instructions']
      @events = doc['shipment']['tracking'].map do |s|
        ServiceProviderTrackingIntegration::TrackingEvent.new(
          s['description'],
          SafexpressTrackingIntegration.map_status_type(s['status']),
          Time.zone.parse(s['date']),
          s['description'],
          s['description']
        )
      end
    end

    def latest_event
      e = @events.select{|a| a.type == Event::DELIVERED}
      if e.present?
        e.first
      else
        @events.sort_by { |e| e.time}.pop
      end
    end

    def delivered?
      latest_event.type == Event::DELIVERED
    end

    def delivery_attempt_failed?
      latest_event.type == Event::DELIVERY_ATTEMPT_FAILED
    end

    def event_already_recorded?
      time = latest_event.time - 2.minutes
      @lr.events.where("occurred_at >= ?", time)
                .where(event_type: [Event::DELIVERY_ATTEMPT_FAILED, Event::IN_TRANSIT])
                .present?
    end

    private
    def get_document(lr)
      query = { 'docNo': lr,
                'docType': 'WB'}
      res = nil
      begin
        url = SafexpressTrackingIntegration.url
        res = HttpSender.new(url,nil).post_json(query.to_json)   
      rescue => e
        raise ShipxException.new("Could not connect to Safexpress server (#{e.message})", self)
      else
        JSON.parse(res.try(:body)) if res.present? && res.respond_to?(:body)
      end
    end
  end
end
