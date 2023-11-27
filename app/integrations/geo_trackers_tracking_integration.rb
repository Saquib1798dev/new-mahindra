class GeoTrackersTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :geotrackers) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Sical") unless @url.present?
      @url.presence || GeoTrackersTrackingIntegration::URL
    end

    def skip_ssl_validation
      auto_track_params[:skip_ssl_validation].nil? ? true : auto_track_params[:skip_ssl_validation].present?
    end

    def authorization
      @authorization ||= auto_track_params[:Authorization].presence || nil
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def map_status_type(status_type)
      case status_type
      when 'Delivered'
        Event::DELIVERED
      when 'Arrived'
        Event::IN_TRANSIT
      when 'Out for next station'
        Event::IN_TRANSIT
      else
        Event::IN_TRANSIT
      end
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id])
    end

    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end
  end

  def initialize(company)
    @company = company
  end

  def track_eventable(lr)
		return lr if lr.is_a?(Manifest)
		lr.respond_to?(:challan) && lr.challan.present? ? lr.challan : lr
  end
  
  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr
      doc = get_document(lr)
      body = JSON.parse(doc.try(:body))
      @expected_delivery_date = ""
      @receiver = ""
      @status = 'In-transit'
      @notes = ""
      @events = parse_response(body)
    end

    def latest_event
      @events
    end

    def delivered?
      false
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

    def parse_response(body)
      ServiceProviderTrackingIntegration::TrackingEvent.new("In-Transit",Event::IN_TRANSIT,last_communication_time(body),"",body["location"]["locStr"],body["location"]["lattitude"],body["location"]["longitude"],body["location"]["Temperature"])
    end

    def last_communication_time(body)
      Time.strptime(body["location"]['timestamp'].to_s,"%Q") 
    end

    private
    def get_document(lr)
      gps_identifier = gps_identifier(lr)
      raise ShipxException.new("Incorrect Gps Device", self) if gps_identifier.blank?
      begin
        res = HttpSender.new(GeoTrackersTrackingIntegration.url + URI.encode(gps_identifier), GeoTrackersTrackingIntegration.skip_ssl_validation).get(post_params)
        return res
      rescue => e
        raise ShipxException.new("Could not connect to geotrackers tracking server #{e.message}", self)
      end
    end

    def gps_identifier(lr)
      return nil unless lr.present? && lr.respond_to?(:challan)
      lr.challan.try(:gps_device).try(:identifier)
    end

    def post_params
      {"Authorization" => GeoTrackersTrackingIntegration.authorization}
    end

  end
end
