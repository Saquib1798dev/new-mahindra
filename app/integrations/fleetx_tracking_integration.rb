require 'shipx/shipx_geo_coder'

class FleetxTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :fleetx) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for Fleetx") unless @url.present?
      @url.presence || FleetxTrackingIntegration::URL
    end

    def login_url
      @login_url ||= auto_track_params[:login_url]
      Rails.logger.warn("No LOGIN URL specified for Fleetx") unless @login_url.present?
      @login_url.presence || FleetxTrackingIntegration::URL
    end

    def skip_ssl_validation
      auto_track_params[:skip_ssl_validation].nil? ? true : auto_track_params[:skip_ssl_validation].present?
    end

    def user_token
      @user_token ||= auto_track_params[:user_token]
    end

    def user_name
      @user_name ||= auto_track_params[:user_name]
    end

    def password
      @password ||= auto_track_params[:password]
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

    def can_track_manually?
      @auto_track_manually ||= auto_track_params[:auto_track_manually].presence || false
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
    attr_accessor :lr, :pickup_date, :expected_delivery_date, :receiver, :status, :notes, :events, :url, :user_token, :login_url
    
    def initialize(lr)
      @lr = lr
      @url = FleetxTrackingIntegration.url
      @login_url = FleetxTrackingIntegration.login_url
      @user_token = FleetxTrackingIntegration.user_token
      doc = get_document(lr)
      body = JSON.parse(doc.try(:body))
      @expected_delivery_date = ""
      @receiver = ""
      @status = 'In-transit'
      @notes = ""
      @events = parse_response(body)
    end

    def vehicle_number
      lr&.challan&.vehicle_number&.to_s
    end

    def latest_event
      @events
    end

    def delivered?
      false
    end

    def shipx_customer_id
      lr&.shipx_customer&.id
    end

    def delivery_attempt_failed?
      latest_event.type == Event::DELIVERY_ATTEMPT_FAILED
    end

    def event_already_recorded?
      time = latest_event.time - 2.minutes
      lr.events.where("occurred_at >= ?", time)
                .where(event_type: [Event::DELIVERY_ATTEMPT_FAILED, Event::IN_TRANSIT])
                .present?
    end

    def parse_response(body)
      ServiceProviderTrackingIntegration::TrackingEvent.new("In-transit",Event::IN_TRANSIT,last_communication_time(body),"",event_location(body),latitude(body),longitude(body))
    end

    def last_communication_time(body)
      DateTime.parse(body.try(:[], "lastStatusTime"))
    end

    def latitude(body)
      body["latitude"]
    end

    def longitude(body)
      body["longitude"]
    end

    def event_location(body)
      location = body["address"]
      return location if location.present?
      lat = body["latitude"]
      lng = body["longitude"]
      lat_lng_str = "#{lat}, #{lng}" if lat.present? && lng.present?
      loc = ShipxGeoCoder.reverse_geocode(lat_lng_str, shipx_customer_id) if lat_lng_str.present?
      selected = loc.all.select{|x| x.city.present? && x.respond_to?(:accuracy) && x.accuracy.to_i > 4}.sort_by{|x| x.accuracy.to_i}.last.presence || loc

      return "Unknown Location #{lat_lng_str}" if loc.try(:country_code).blank? 
      location = selected.try(:formatted_address).present? ? selected.try(:formatted_address) : [selected.try(:street_name), selected.try(:street_address), selected.try(:city), selected.try(:state_name)].reject(&:blank?).join(',')
    end

    private
    def get_document(lr)
      code = ""
      gps_identifier = gps_identifier(lr)
      raise ShipxException.new("Fleetx: Incorrect Gps Device", self) if gps_identifier.blank?
      begin       
        res = track_vehicle
        code = res.code
        Rails.logger.info "Fleetx: Response.  #{res.try(:body)}"
        raise ShipxException.new("response code:#{res.try(:code)} body: #{res.try(:body)}", self) if raise_exception?(res)
        return res
      rescue => e
        if code == "401"
          get_user_token
          res = track_vehicle
          raise ShipxException.new("response code:#{res.try(:code)} body: #{res.try(:body)}", self) if raise_exception?(res)
          return res
        else
          raise ShipxException.new("Fleetx: Could not connect to Fleetx server #{e.message}", self)
        end
      end
    end

    def get_user_token
      headers = {Authorization: "Basic ZmxlZXR4OnNlY3JldA=="}
      form_data = {username: FleetxTrackingIntegration.user_name, password: FleetxTrackingIntegration.password, grant_type: 'password'}
      res = HttpSender.new(login_url, false).post_form(form_data, headers)
      @user_token = JSON.parse(res.body).try(:[], "access_token")
    end

    def track_vehicle
      res = HttpSender.new(url.clone.concat(vehicle_number), FleetxTrackingIntegration.skip_ssl_validation).get(Authorization: "Bearer #{user_token}")
    end

    def gps_identifier(lr)
      return nil unless lr.present? && lr.respond_to?(:challan)
      lr.challan.try(:gps_device).try(:identifier)
    end

    def raise_exception?(res)
      return true if res.try(:code).try(:strip) != '200'
      res_body = JSON.parse(res.body) if res.try(:body).present?
      return true if res_body.blank? || res_body['error'].present?
      false
    end
  end
end
