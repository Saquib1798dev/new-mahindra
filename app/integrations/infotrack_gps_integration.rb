require 'shipx/shipx_geo_coder'

class InfotrackGpsIntegration
  GPS_FREQUENCY    = 120
  attr_reader :company, :user

  class << self
    def gps_params
      @gps_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :infotrack) || {}
    end

    def gps_params_for(company_id)
      company_id.present? && gps_params[company_id.to_s.to_sym] || gps_params
    end

    def send_trip_dtl_url(company_id)
      url = gps_params_for(company_id)[:url]
      Rails.logger.warn("No url specified for infotrack to send trip detail.") unless url.present?
      url
    end

    def login_url(company_id)
      login_url = gps_params_for(company_id)[:login_url]
      Rails.logger.warn("No url specified for Login.") unless login_url.present?
      login_url
    end

    def token_url(company_id)
      token_url = gps_params_for(company_id)[:token_url]
      Rails.logger.warn("No url specified to get Token.") unless token_url.present?
      token_url
    end

    def login_name(company_id)
      login_name = gps_params_for(company_id)[:username]
      Rails.logger.warn("No login name specified for Login.") unless login_name.present?
      login_name
    end

    def login_password(company_id)
      login_password = gps_params_for(company_id)[:password]
      Rails.logger.warn("No Password specified for Login.") unless login_password.present?
      login_password
    end

    def gps_frequency(company_id, shipper_id=-999)
      return InfotrackGpsIntegration::GPS_FREQUENCY if gps_params_for(company_id)[:frequency_by_shipper].blank?
      gps_params_for(company_id)[:frequency_by_shipper][shipper_id.to_s.to_sym].presence ||
        gps_params_for(company_id)[:frequency_by_shipper][:default].presence ||
          InfotrackGpsIntegration::GPS_FREQUENCY
    end
  end

  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "Shipment")
    Rails.logger.info "Info: location data from Info: #{shipment_params}"
    data = GeoLocation.new(company, shipment_params)

    Rails.logger.info "Info: Received track location started #{data.mobile_number} #{data.shipment_identifier}"
    PhoneGeolocation.create!(phone_number: data.mobile_number,
                              shipment_identifier: data.shipment_identifier,
                              logged_at: data.logged_at,
                              lat: data.lat,
                              lng: data.lng,
                              event_type: data.event_type,
                              event_location: data.event_location,
                              event_location_facility_id: data.event_location_facility_id,
                              vehicle_number: data.vehicle_number,
                              eventable_id: data.eventable_id,
                              eventable_type: data.eventable_type,
                              temperature: data.temperature
                             )
    Rails.logger.info "Info: Received track location ended #{data.mobile_number} #{data.shipment_identifier} #{data.try(:event_type)} #{data.try(:event_time)}"
  end

  def send_dispatch_event(challan)
    Rails.logger.info "Info: Dispatch"
    Dispatch.new(challan).try(:transmit)
  end

  def send_delivery_event(challan)
    Delivery.new(challan).try(:transmit)
  end

end

class InfotrackGpsIntegration::GeoLocation
  attr_reader :company, :shipment

  def initialize(company, data={})
    raise APIError.new(message: "Info: Invalid Parameters for GPS data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @shipment = data
    validate
  end

  def shipx_customer_id
    company&.shipx_customer&.id
  end

  def mobile_number
    TranstechHelper.normalize_phone(shipment["DriverPhoneNumber"], false)
  end

  def shipment_identifier
    shipment["ShipmentId"]
  end

  def vehicle_number
    shipment["VehicleNumber"].presence || ""
  end

  def logged_at
    (event_time.present? && Time.zone.parse(event_time)) || Time.current
  end

  def lat
    stop["Latitude"]
  end

  def lng
     stop["Longitude"]
  end

  def event_type
    shipment["Event"].presence || Event::IN_TRANSIT
  end

  def event_location_facility_id
    stop["LocationId"]
  end

  def event_location
    location = stop["Location"].to_s.strip
    return location if location.present?
    if event_type == Event::VEHICLE_REACHED && event_location_facility_id.present?
      facility_name = Facility.find_by_id(event_location_facility_id).try(:full_name)
      return facility_name if facility_name.present?
    end
    lat_lng_str = "#{lat}, #{lng}" if lat.present? && lng.present?
    loc = ShipxGeoCoder.reverse_geocode(lat_lng_str, shipx_customer_id) if lat_lng_str.present?
    selected = loc.all.select{|x| x.city.present? && x.respond_to?(:accuracy) && x.accuracy.to_i > 4}.sort_by{|x| x.accuracy.to_i}.last.presence || loc
    return "Unknown Location #{lat_lng_str}" if loc.try(:country).blank?
    location = selected.try(:formatted_address).present? ? selected.try(:formatted_address) : [selected.try(:street_name), selected.try(:street_address), selected.try(:city), selected.try(:state_name)].reject(&:blank?).join(',')
  end

  def event_time
    shipment["EventTime"]
  end

  def eventable
    return nil if shipment_identifier.blank?
    @eventable ||= PhoneGeolocation.find_shipment_by(shipment_identifier, {driver_phone_number: mobile_number, vehicle_number: vehicle_number, gps_identifier: gps_identifier})
  end

  def eventable_id
    eventable.try(:id)
  end

  def eventable_type
    return nil unless eventable.present?
    eventable.is_a?(Manifest) ? 'Manifest' : eventable.type
  end

  def temperature
    stop.try(:[], "Temperature")
  end

  def gps_identifier
    shipment["GPSUnitId"]
  end

  private

  def validate
    errors = []
    errors.push("Info: Unknown Trip/Challan") unless shipment_identifier.present?
    errors.push("Info: No coordinate information") unless lat.present? && lng.present?
    errors.push("Info: No stop information") unless stop.present?

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def stop
    shipment["Stop"] || {}
  end

end

class InfotrackGpsIntegration::Dispatch
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Info: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    send_trip_dtl_url = InfotrackGpsIntegration.send_trip_dtl_url(shipx_customer_id)
    return unless send_trip_dtl_url.present?

    Rails.logger.info "Info: sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} JSON : #{json}"
    res = HttpSender.new(send_trip_dtl_url).post_json(json)
    Rails.logger.info "Info: received GPS Dispatch update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Info: Unable to send dispatch data. code: #{res.code} body: #{res.body}", self) if res.blank? || raise_exception?(res)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: #{response_hash["message"]}"
    response_hash
  end

  private

  def json
    builder = { ShipmentId: gps_shipment_id, VehicleNo: challan.try(:vehicle_number), TripStartTime: format_time(dispatch_date), TripEndTime: format_time(eta_time), 
                Remarks: "", TemperatureRange: "", SetTemperature: 0, DriverName: challan.try(:driver1_name),
                DriverMobileNumber: driver_mobile, TruckType: challan&.truck_category_name, Param13: gps_device_id,
                StopNumber: number_of_stop, Status: 0, ContainersNumber: lr_numbers, ContainersSize: truck_size, Transporter: vendor,
                Waypoints: stops, Frequency: InfotrackGpsIntegration.gps_frequency(shipx_customer_id, shipper_id), ApiToken: get_login }
    builder.to_json
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

  def driver_mobile
    @driver_mobile ||= TranstechHelper.parse_mobile_number(challan.try(:driver1_mobile_number))
  end

  def gps_shipment_id
    @gps_shipment_id ||= requestable.try(:number)
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end


  def eta_time
    @eta_time ||= challan.try(:eta)
  end

  def vendor
    @vendor ||= challan.service_provider.try(:name)
  end

  def stops
    return @stops if @stops.present?
    sequence = 0
    @stops = challan.tracking_stops(true).compact.map do |stop|
      stop_attributes(stop, sequence+=1) if stop.present? && stop[:coordinate].try(:lat).present?
    end.compact
  end

  def stop_attributes(stop, seq)
    return unless stop.present? && stop[:coordinate].try(:lat).present?
    Hash.new.tap do |h|
      h["Sno"]          = seq
      h["Location_Id"]  = stop[:location_db_id].presence || ""
      h["LocationName"] = stop[:location_id].try(:[], 0..499)
      h["Address"]      = stop_adress(stop)
      h["Lat"]          = stop[:coordinate].try(:lat)
      h["Lon"]          = stop[:coordinate].try(:lng)
      h["ExpectedArrival"]   = format_time(stop[:exp_arrival_time]).presence || ""
      h["ExpectedDepenture"] = format_time(stop[:exp_departure_time]).presence || ""
    end
  end

  def stop_adress(stop)
    stop_coordinate = stop[:coordinate]
    case stop_coordinate&.coordinatable_type
    when "Facility" then stop_coordinate.try(:coordinatable)&.address
    when "Waypoint" then stop_coordinate.try(:coordinatable)&.display_name
    else
      stop_coordinate.try(:coordinatable).respond_to?(:address) ? stop_coordinate.try(:coordinatable)&.address : ""
    end
  end

  def format_time(t)
    t.try(:strftime, '%Y-%m-%dT%H:%M:%S')
  end

  def dispatch_date
    challan.try(:dispatch_date)
  end

  def truck_size
    challan.try(:truck_category).try(:truck_size).try(:name)
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def shipper_id
    requestable.try(:shipper_id).presence || ""
  end

  def number_of_stop
    requestable.is_a?(Manifest) ? requestable.planned_stops.count : 0
  end

  def get_login
    lgn_url      = InfotrackGpsIntegration.login_url(shipx_customer_id)
    lgn_name     = InfotrackGpsIntegration.login_name(shipx_customer_id)
    lgn_password = InfotrackGpsIntegration.login_password(shipx_customer_id)
    login_json   = { Login: lgn_name, Password: lgn_password, content_type: 'application/json' }.to_json

    Rails.logger.info "Info: sending login information: #{Time.current}"
    res = HttpSender.new(lgn_url).post_json(login_json)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: received token: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if response_hash.blank? || raise_exception?(res)
     raise ShipxException.new("Info: Unable to login: #{response_hash["message"]}", self)
    elsif response_hash["status"] == "0"
     return get_token
    else
     return response_hash["message"]
    end
  end

  def get_token
    token_url    = InfotrackGpsIntegration.token_url(shipx_customer_id)
    lgn_name     = InfotrackGpsIntegration.login_name(shipx_customer_id)
    lgn_password = InfotrackGpsIntegration.login_password(shipx_customer_id)
    login_json   = { Login: lgn_name, Password: lgn_password, content_type: 'application/json' }.to_json

    Rails.logger.info "Info: sending information to get Token: #{Time.current}"
    res = HttpSender.new(token_url).post_json(login_json)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: received token: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if response_hash.blank? || raise_exception?(res)
     raise ShipxException.new("Info: Unable to get Token: #{response_hash["message"]}", self)
    else
     return response_hash["message"]
    end
  end

  def lr_numbers
    requestable.is_a?(Manifest) ? requestable&.added_lrs.map(&:number).join(", ") : ""
  end

end

class InfotrackGpsIntegration::Delivery
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Info: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    send_trip_dtl_url = InfotrackGpsIntegration.send_trip_dtl_url(shipx_customer_id)
    return unless send_trip_dtl_url.present?

    Rails.logger.info "Info: sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} JSON : #{json}"
    res = HttpSender.new(send_trip_dtl_url).post_json(json)
    Rails.logger.info "Info: received GPS Delivery update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Info: Unable to send delivery data. code: #{res.code} body: #{res.body}", self) if res.blank? || raise_exception?(res)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: #{response_hash["message"]}"
    response_hash
  end

  private

  def json
    builder = { ShipmentId: gps_shipment_id, VehicleNo: challan.try(:vehicle_number), TripStartTime: format_time(dispatch_date), TripEndTime: format_time(eta_time),
                Remarks: "", TemperatureRange: "", SetTemperature: 0, DriverName: challan.try(:driver1_name),
                DriverMobileNumber: driver_mobile, TruckType: challan&.truck_category_name, Param13: gps_device_id,
                StopNumber: number_of_stop, Status: 1, ContainersNumber: lr_numbers, ContainersSize: truck_size, Transporter: vendor,
                Waypoints: stops, Frequency: InfotrackGpsIntegration.gps_frequency(shipx_customer_id, shipper_id), ApiToken: get_login }
    builder.to_json
  end

  def lr_numbers
    requestable.is_a?(Manifest) ? requestable&.added_lrs.map(&:number).join(", ") : ""
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

  def driver_mobile
    @driver_mobile ||= TranstechHelper.parse_mobile_number(challan.try(:driver1_mobile_number))
  end

  def gps_shipment_id
    @gps_shipment_id ||= requestable.try(:number)
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end


  def eta_time
    @eta_time ||= challan.try(:eta)
  end

  def vendor
    @vendor ||= challan.service_provider.try(:name)
  end

  def stops
    return @stops if @stops.present?
    sequence = 0
    @stops = challan.tracking_stops(true).compact.map do |stop|
      stop_attributes(stop, sequence+=1) if stop.present? && stop[:coordinate].try(:lat).present?
    end.compact
  end

  def stop_attributes(stop, seq)
    return unless stop.present? && stop[:coordinate].try(:lat).present?
    Hash.new.tap do |h|
      h["Sno"]          = seq
      h["Location_Id"]  = stop[:location_db_id].presence || ""
      h["LocationName"] = stop[:coordinate].try(:coordinatable)&.name
      h["Address"]      = stop_adress(stop)
      h["Lat"]          = stop[:coordinate].try(:lat)
      h["Lan"]          = stop[:coordinate].try(:lng)
      h["ExpectedArrival"]   = format_time(stop[:exp_arrival_time]).presence || ""
      h["ExpectedDepenture"] = format_time(stop[:exp_departure_time]).presence || ""
    end
  end

  def stop_adress(stop)
    stop_coordinate = stop[:coordinate]
    case stop_coordinate&.coordinatable_type
    when "Facility" then stop_coordinate.try(:coordinatable)&.address
    when "Waypoint" then stop_coordinate.try(:coordinatable)&.display_name
    else
      stop_coordinate.try(:coordinatable).respond_to?(:address) ? stop_coordinate.try(:coordinatable)&.address : ""
    end
  end

  def format_time(t)
    t.try(:strftime, '%Y-%m-%dT%H:%M:%S')
  end

  def dispatch_date
    challan.try(:dispatch_date)
  end

  def truck_size
    challan.try(:truck_category).try(:truck_size).try(:name)
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def shipper_id
    requestable.try(:shipper_id).presence || ""
  end

  def number_of_stop
    requestable.is_a?(Manifest) ? requestable.planned_stops.count : 0
  end

  def get_login
    lgn_url      = InfotrackGpsIntegration.login_url(shipx_customer_id)
    lgn_name     = InfotrackGpsIntegration.login_name(shipx_customer_id)
    lgn_password = InfotrackGpsIntegration.login_password(shipx_customer_id)
    login_json   = { Login: lgn_name, Password: lgn_password, content_type: 'application/json' }.to_json

    Rails.logger.info "Info: sending login information: #{Time.current}"
    res = HttpSender.new(lgn_url).post_json(login_json)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: received token: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if response_hash.blank? || raise_exception?(res)
     raise ShipxException.new("Info: Unable to login: #{response_hash["message"]}", self)
    elsif response_hash["status"] == "0"
     return get_token
    else
     return response_hash["message"]
    end
  end

  def get_token
    token_url    = InfotrackGpsIntegration.token_url(shipx_customer_id)
    lgn_name     = InfotrackGpsIntegration.login_name(shipx_customer_id)
    lgn_password = InfotrackGpsIntegration.login_password(shipx_customer_id)
    login_json   = { Login: lgn_name, Password: lgn_password, content_type: 'application/json' }.to_json

    Rails.logger.info "Info: sending information to get Token: #{Time.current}"
    res = HttpSender.new(token_url).post_json(login_json)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info "Info: received token: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if response_hash.blank? || raise_exception?(res)
     raise ShipxException.new("Info: Unable to get Token: #{response_hash["message"]}", self)
    else
     return response_hash["message"]
    end
  end
 end