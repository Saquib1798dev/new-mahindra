class FirstFlightTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''
  USERNAME = ''
  PASSWORD = ''


  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :first_flight) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for First Flight") unless @url.present?
      @url.presence || FirstFlightTrackingIntegration::URL
    end

    def username
      @username ||= auto_track_params[:username]
      Rails.logger.warn("No Username specified for  First Flight") unless @username.present?
      @username.presence || FirstFlightTrackingIntegration::USERNAME
    end

    def password
      @password ||= auto_track_params[:password]
      Rails.logger.warn("No Password specified for  First Flight") unless @password.present?
      @password.presence || FirstFlightTrackingIntegration::PASSWORD
    end

    def user
      @user ||= User.find_by_id(auto_track_params[:user_id]).presence
    end

    def map_status_type(status_type)
      case status_type
      when 'Delivered'
        Event::DELIVERED
      else
        Event::IN_TRANSIT
      end
    end

    def get_time_based_on_type(doc)
      status_type = doc['status']
      case status_type
      when 'Delivered'
        doc['deliveryDate']
      when 'Out For Delivery'
        doc['outForDeliveryDate']
      when 'In Transit'
        doc['bookingDate']
      when 'Arrived At Destination'
        doc['destHubDate']
      else
        doc['bookingDate']
      end
    end

    def location_based_on_type(doc)
      status_type = doc['status']
      case status_type
      when 'Delivered'
        doc['trcDeliveryOffice']
      when 'Out For Delivery'
        doc['outForDeliveryOffice']
      when 'In Transit'
        doc['bookingOffice']
      when 'Arrived At Destination'
        doc['destHubOffice']
      else
        doc['bookingOffice']
      end
    end

    def image_available?
      @image_available ||= auto_track_params[:image_available].presence || false
    end
  end

  def initialize(company)
    @company = company
  end

  class ApiClient
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events

    def initialize(lr)
      @lr = lr

      doc = get_document(lr)

      raise ShipxException.new("Blank response for #{lr.number}", self) if doc.blank?
      raise Shipx::AutotrackFailure, "Lr No. #{lr.number} is not valid" if doc.blank?
      @expected_delivery_date = doc["deliveryDate"].to_date if doc["deliveryDate"].present?
      @receiver = doc["receiverName"]
      @status = doc["status"]
      @notes = doc["bookingStatus"]

      @events = ServiceProviderTrackingIntegration::TrackingEvent.new("In-transit",
          FirstFlightTrackingIntegration.map_status_type(@status),
          Time.zone.parse(FirstFlightTrackingIntegration.get_time_based_on_type(doc)),
          FirstFlightTrackingIntegration.location_based_on_type(doc),
          FirstFlightTrackingIntegration.location_based_on_type(doc))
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
      res = nil
      begin
        url = URI.parse(FirstFlightTrackingIntegration.url)
        json_data = {"bookings":[{"consignmentNo": lr.number}]}.to_json
        res = Net::HTTP.new(url.host, url.port).start do |http|
        req = Net::HTTP::Post.new(url)
        req.content_type = 'application/json'
        req.basic_auth FirstFlightTrackingIntegration.username, FirstFlightTrackingIntegration.password
        req.body = json_data
        res = http.request(req)
      end
      rescue => e
        raise ShipxException.new("Could not connect to First Flight server (#{e.message})", self)
      else
        js_p = JSON.parse(res.body)["trackingProcess"] if res.body.present? && res.respond_to?(:body)
        js_p[0] if js_p.present?
      end
    end
  end
end
