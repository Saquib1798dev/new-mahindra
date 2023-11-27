class DelhiveryTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''
  USERNAME = ''
  PASSWORD = ''
  TOKEN = ''
  @@token = ''
  @@time = Time.now-1.day


  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :delhivery) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Delhivery") unless @url.present?
      @url.presence || DelhiveryTrackingIntegration::URL
    end

    def username
      @username ||= auto_track_params[:username]
      Rails.logger.warn("No Username specified for Delhivery") unless @username.present?
      @username.presence || DelhiveryTrackingIntegration::USERNAME
    end

    def password
      @password ||= auto_track_params[:password]
      Rails.logger.warn("No Password specified for Delhivery") unless @password.present?
      @password.presence || DelhiveryTrackingIntegration::PASSWORD
    end

    def token
      @@token = (@@token.blank? || @@time < (Time.current-22.hours)) ? DelhiveryTrackingIntegration.get_token : @@token
      @@time = (@@time < (Time.current-22.hours)) ? Time.current : @@time
      Rails.logger.warn("No Token specified for Delhivery") unless @@token.present?
      @@token.presence || DelhiveryTrackingIntegration::TOKEN
    end

    def get_token
      res = nil
      uri = URI.parse(DelhiveryTrackingIntegration.url+"/ums/login")
      begin
      Net::HTTP.start(uri.host, uri.port, :use_ssl => uri.scheme == "https") do |http|
        req = Net::HTTP::Post.new(uri)
        req.content_type = 'application/json'
        req.body = {"username": DelhiveryTrackingIntegration.username,"password": DelhiveryTrackingIntegration.password}.to_json
        res = http.request(req)
      end
      json_data = JSON.parse(res.body)["jwt"] if res.respond_to?(:body) && res.body.present?
      rescue => e
        nil
      end
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def map_status_type(status_type)
      case status_type
      when 'DELIVERED'
        Event::DELIVERED
      else
        Event::IN_TRANSIT
      end
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id]).presence
    end

    def can_track_manually?
      @auto_track_manually ||= auto_track_params[:auto_track_manually].presence || false
    end
    
    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end
  end

  def initialize(company)
    @company = company
  end

  def get_pod_image(lr)
    url = pod_image_url(lr)
    raise ShipxException.new("pod image url is not available for #{lr.number}; url: #{url}", self) unless url.present? && url.size > 7
    extn = url.gsub(/^.*\.(.*)\?.*$/,'\1')
    begin
      data = HTTPClient.new.get(url).try(:body)
      Magick::ImageList.new.from_blob(data) #checking validity of image
      data = TranstechHelper.resize_img(data, extn)
      process_pod_image(lr, data, extn)
    rescue => e
      raise ShipxException.new("Error while processing pod image for #{lr.number} #{e.message}", self)
    end
  end

  def process_pod_image(lr, data, extn=nil)
    Lr.transaction do
      extn = "jpg" if extn.blank?
      pod_file = File.new(File.join(Dir.tmpdir, lr.number + '.' + extn), 'wb')
      pod_file.write(data)
      lr.attachments.create!(document: pod_file, document_type: 'EPOD', creator: self.class.user, created_at: Time.current)
      lr.record_pod_event!(lr.serving_facility_at_destination, self.class.user.try(:id), Time.current, 'EPOD Copy Received', Event::EPOD_COPY_RECEIVED)
      File.unlink(pod_file)
    end
  end

  def pod_image_url(lr)
    res = nil
    begin
      query = "/v2/pod/#{lr.number}"
      uri = URI.parse(DelhiveryTrackingIntegration.url+query)
      Net::HTTP.start(uri.host, uri.port,:use_ssl => uri.scheme == 'https') do |http|
        request = Net::HTTP::Get.new(uri)
        request["Authorization"] = "Bearer "+DelhiveryTrackingIntegration.token
        res = http.request(request)
        pod_url = JSON.parse(res.body).first
      end
    rescue => e
      nil # just return nothing
    end
  end

  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr

      doc = get_document(lr)

      raise Shipx::AutotrackFailure, "Lr No. #{lr.number} is not valid" if doc.blank?
      @expected_delivery_date = doc["estimated_date"].try(:to_date)
      @receiver = ""
      @status = DelhiveryTrackingIntegration.map_status_type(doc["status"])
      @notes = ""
      @events = ServiceProviderTrackingIntegration::TrackingEvent.new(
          "In-transit",
          @status,
          Time.zone.parse(doc["timestamp"]),
          doc["location"],
          doc["location"]
        )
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
      query = "/v2/track/#{lr.number}"
      res = nil
      begin
        res = HttpSender.new(DelhiveryTrackingIntegration.url + query).get
      rescue => e
        raise ShipxException.new("Could not connect to Delhivery server #{lr.number} (#{e.message})", self)
      end
      return nil unless res.present? && res.respond_to?(:code) && res.respond_to?(:body) 
      raise ShipxException.new("Error from Delhivery server #{lr.number} (#{res.body})", self) if res.code != "200"
      JSON.parse(res.body)
    end
  end
end
