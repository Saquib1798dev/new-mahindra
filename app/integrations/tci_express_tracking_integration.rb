class TciExpressTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''
  WSDL = ''
  USERNAME = ''
  PASSWORD = ''
  POD_URL = ''

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :tci_express) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Tci") unless @url.present?
      @url.presence || TciExpressTrackingIntegration::URL
    end

    def wsdl
      @wsdl ||= auto_track_params[:wsdl]
      Rails.logger.warn("No wsdl specified for Tci") unless @url.present?
      @wsdl.presence || TciExpressTrackingIntegration::WSDL
    end
    
    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def username
      @username ||= auto_track_params[:username]
      Rails.logger.warn("No Username specified for Tci") unless @username.present?
      @username.presence || TciExpressTrackingIntegration::USERNAME
    end

    def skip_ssl_verify
      sap_params[:skip_ssl_verify].present?
    end

    def password
      @password ||= auto_track_params[:password]
      Rails.logger.warn("No Password specified for Tci") unless @password.present?
      @password.presence || TciExpressTrackingIntegration::PASSWORD
    end

    def pod_url
      @pod_url ||= auto_track_params[:pod_url]
      Rails.logger.warn("No POD Url specified for Tci") unless @pod_url.present?
      @pod_url.presence || TciExpressTrackingIntegration::POD_URL
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id]).presence
    end

    def map_status_type(status_type)
      case status_type
      when 'D00'
        Event::DELIVERED
      else
        Event::IN_TRANSIT
      end
    end

    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end
  end

  def initialize(company)
    @company = company
  end

  def get_pod_image(lr)
    res = nil
    url = TciExpressTrackingIntegration.pod_url%{user_id: TciExpressTrackingIntegration.username,awb: lr.number}
    raise ShipxException.new("pod image url is not available for #{lr.number}; url: #{url}", self) unless url.present? && url.size > 7
    begin
      res = HttpSender.new(url, true).get
      raise ShipxException.new("Error while processing pod image for #{lr.number}: Original image is not available", self) if res.blank? || res["imagetype"].to_s.upcase != "ORIGINAL"
      xml_res = Nokogiri.parse(res.body)
      data = xml_res.xpath('//img').attr('src').text()
      #Magick::ImageList.new.from_blob(data) #checking validity of image
      process_pod_image(lr, data)
    rescue => e
      raise ShipxException.new("Error while processing pod image for #{lr.number} #{e.message}", self)
    end
  end

  def process_pod_image(lr, data)
    Lr.transaction do
      pod_file = parse_image(data)
      lr.attachments.create!(document: pod_file, document_type: 'EPOD', creator: self.class.user, created_at: Time.current)
      lr.record_pod_event!(lr.serving_facility_at_destination, self.class.user.try(:id), Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
      File.unlink(@tempfile)
    end
  end

  def parse_image(data)
      in_content_type, encoding, string = data.split(/[:;,]/)[1..3]
      filename = "1.jpg"
      org_content_type = "image/jpeg"
      @tempfile = Tempfile.new(filename)
      @tempfile.binmode
      @tempfile.write Base64.decode64(string)
      @tempfile.rewind
      attr_name = "pod_image"
      content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
      headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"
      extension = content_type.match(/gif|jpeg|png/).to_s

      ActionDispatch::Http::UploadedFile.new({
        headers: headers,
        tempfile: @tempfile,
        content_type: content_type || org_content_type,
        filename: filename
      })
  end

  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr
      doc = get_document(lr)
      raise ShipxException.new("Blank response for #{lr.number}", self) if doc.try(:[],:message).blank?
      raise Shipx::AutotrackFailure, "Lr No. #{lr.number} is not valid" if doc.try(:[],:message).blank?
      @expected_delivery_date = doc[:@schedule_delivery_date]
      @receiver = lr.consignee_name.presence || "consignee"
      message = doc[:message]
      message = message.last if message.respond_to?(:last)
      event_code = message[:event_code]
      event_time = Time.parse(message[:event_date]+' '+message[:event_time])
      location = message[:event_place]
      @status = TciExpressTrackingIntegration.map_status_type(event_code)
      @notes = message[:event_description]
      @events = ServiceProviderTrackingIntegration::TrackingEvent.new("In-transit",
          @status,
          event_time,
          location,
          @notes)
    end

    def format_date(date)
      return "" unless date.present? && date.respond_to?(:strftime)
      date.strftime("%Y-%m-%d")
    end

    def latest_event
      @events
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
      result = nil
      begin
       _message = {"pConsignmentNumber"=>lr.number, "pUserProfile"=>{"UserID"=>TciExpressTrackingIntegration.username, "Password"=>TciExpressTrackingIntegration.password}}
        res = client.call(:get_consignment_response_message,message: _message)
        result_body = res.body.try(:[], :get_consignment_response_message_response).try(:[], :get_consignment_response_message_result) if res.present?
        result = result_body.try(:[], :response_message).try(:[], :consignment) if result_body.present?
      rescue => e
        raise ShipxException.new("Could not connect to Tci server for #{lr.number} (#{e.message})", self)
      end
      result
    end

    def client
      Savon.client do |globals|
        globals.wsdl TciExpressTrackingIntegration.wsdl
        globals.log false
        globals.unwrap true
      end
        
    end
  end
end
