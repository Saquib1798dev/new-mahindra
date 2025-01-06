require 'shipx/shipx_geo_coder'

class ElixiaMarketTrackingIntegration < ServiceProviderTrackingIntegration
  URL = ''

  class << self
    def auto_track_params
      @auto_track_params ||= defined?(AUTO_TRACK_INTEGRATION_PARAMS) && AUTO_TRACK_INTEGRATION_PARAMS.try(:[], :elixia_market) || {}
    end

    def url
      @url ||= auto_track_params[:url]
      Rails.logger.warn("No URL specified for ElixiaMarket") unless @url.present?
      @url.presence || ElixiaMarketTrackingIntegration::URL
    end

    def skip_ssl_validation
      auto_track_params[:skip_ssl_validation].nil? ? true : auto_track_params[:skip_ssl_validation].present?
    end

    def api_key
      @api_key ||= auto_track_params[:userkey]
    end

    def eta_updateable?
      @eta ||= auto_track_params[:eta_updateable].presence || false
    end

    def can_track_manually?
      @auto_track_manually ||= auto_track_params[:auto_track_manually].presence || false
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

    def shipx_customer_id
      lr&.shipx_customer&.id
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
      ServiceProviderTrackingIntegration::TrackingEvent.new("In-transit",Event::IN_TRANSIT,last_communication_time(body),"",event_location(body),latitude(body),longitude(body))
    end

    def last_communication_time(body)
      DateTime.parse(body["Result"].first["timestamp"])
    end

    def latitude(body)
      body["Result"].first["lat"]
    end

    def longitude(body)
      body["Result"].first["lng"]
    end

    def event_location(body)
      location = body["Result"].first["location"]
      return location if location.present?

      lat = body["Result"].first["lat"]
      lng = body["Result"].first["lng"]

      lat_lng_str = "#{lat}, #{lng}" if lat.present? && lng.present?
      loc = ShipxGeoCoder.reverse_geocode(lat_lng_str, shipx_customer_id) if lat_lng_str.present?

      selected = loc.all.select{|x| x.city.present? && x.respond_to?(:accuracy) && x.accuracy.to_i > 4}.sort_by{|x| x.accuracy.to_i}.last.presence || loc

      return "Unknown Location #{lat_lng_str}" if loc.try(:country_code).blank? 
      location = selected.try(:formatted_address).present? ? selected.try(:formatted_address) : [selected.try(:street_name), selected.try(:street_address), selected.try(:city), selected.try(:state_name)].reject(&:blank?).join(',')
    end

    private
    def get_document(lr)
      Rails.logger.info "ElixiaMarket: get_document, id= #{lr.id}, no= #{lr.number}"
      gps_identifier = gps_identifier(lr)
      raise ShipxException.new("Incorrect Gps Device", self) if gps_identifier.blank?
      begin
        _url = ElixiaMarketTrackingIntegration.url.clone.concat(req_json_param)
        Rails.logger.info "ElixiaMarket: get_document, url= #{_url}, id= #{lr.id}, no= #{lr.number}"

        res = HttpSender.new(_url, ElixiaMarketTrackingIntegration.skip_ssl_validation).get
        Rails.logger.info "ElixiaMarket: Response: #{res.try(:body)}, id= #{lr.id}, no= #{lr.number}"

        raise ShipxException.new("ElixiaMarket response code: #{res.try(:code)}, body: #{res.try(:body)}", self) if raise_exception?(res)

        return res
      rescue => e
        raise ShipxException.new("ElixiaMarket: Could not connect to Elixia server, #{e.message}", self)
      end
    end

    def gps_identifier(lr)
      return nil unless lr.present? && lr.respond_to?(:challan)
      lr.challan.try(:gps_device).try(:identifier)
    end

    def req_json_param
      user_key = ElixiaMarketTrackingIntegration.api_key
      vehicle_number = @lr.try(:challan).try(:vehicle_number)
      #vehicle_number = vehicle_number.gsub(/\d+/, ' \0 ').strip

      req_json_param = {'userkey': user_key,'searchstring': vehicle_number}.to_json
    end

    def raise_exception?(res)
      return true if res.try(:code).try(:strip) != '200'
      res_body = JSON.parse(res.body) if res.try(:body).present?
      return true if res_body.blank? || res_body['Status'] != '1' || res_body['Result'].blank?
      false
    end
  end
end
