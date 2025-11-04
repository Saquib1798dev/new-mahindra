require 'shipx/shipx_geo_coder'

class IntutrackGpsIntegration 
  GPS_FREQUENCY    = 1800000
  ORIGIN_STOP      = "P"
  DESTINATION_STOP = "D"
  WAYPOINT_STOP    = "W"
  INTRANSIT_STOP   = "H"
  STOP_TYPE_MAP    = { TransportOrder::ORIGIN_STOP => ORIGIN_STOP, 
                       TransportOrder::DESTINATION_STOP => DESTINATION_STOP, 
                       TransportOrder::WAYPOINT_STOP => WAYPOINT_STOP, 
                       TransportOrder::INTRANSIT_STOP => INTRANSIT_STOP }
  attr_reader :company, :user
  
  class << self
    def gps_params
      @gps_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :intutrack) || {}
    end

    def gps_params_for(company_id)
      company_id.present? && gps_params[company_id.to_s.to_sym] || gps_params
    end
  
    def dispatch_url(company_id)
      dispatch_url = gps_params_for(company_id)[:dispatch_url]
      Rails.logger.warn("No url specified for intutrack dispatch") unless dispatch_url.present?
      dispatch_url
    end

    def delivery_url(company_id)
      delivery_url = gps_params_for(company_id)[:delivery_url]
      Rails.logger.warn("No url specified for intutrack delivery") unless delivery_url.present?
      delivery_url
    end

    def consent_url(company_id)
      consent_url = gps_params_for(company_id)[:consent_url]
      Rails.logger.warn("No url specified for intutrack consent") unless consent_url.present?
      consent_url
    end

    def update_url(company_id)
      update_url = gps_params_for(company_id)[:update_url]
      Rails.logger.warn("No url specified for intutrack update") unless update_url.present?
      update_url
    end

    def reached_destination_url(company_id)
      reached_destination_url = gps_params_for(company_id)[:reached_destination_url]
      Rails.logger.warn("No url specified for intutrack Stop Track") unless reached_destination_url.present?
      reached_destination_url
    end

    def send_consignment_details?(company_id)
      ["true", "y"].include?(gps_params_for(company_id)[:send_consignment_details].to_s.downcase)
    end
  
    def skip_ssl_validation(company_id)
      gps_params_for(company_id)[:skip_ssl_validation].present?
    end

    def gps_frequency(company_id, shipper_id=-999)
      return IntutrackGpsIntegration::GPS_FREQUENCY if gps_params_for(company_id)[:frequency_by_shipper].blank?
      gps_params_for(company_id)[:frequency_by_shipper][shipper_id.to_s.to_sym].presence || 
        gps_params_for(company_id)[:frequency_by_shipper][:default].presence || 
          IntutrackGpsIntegration::GPS_FREQUENCY
    end

    def user_id(company_id)
      user_id = gps_params_for(company_id)[:user_id]
    end

    def consent_implemented?
      true
    end

    def update_implemented?
      true
    end

    def reached_destination_implemented?
      true
    end

    def check_running_state(challan)
      running = true
      shipx_customer_id = challan.shipx_customer.try(:id).to_s
      gps_trip_id = challan.try(:transport_order_extension).try(:gps_trip_id)
      return true if gps_trip_id.blank?
      status_json = {tripId: gps_trip_id}.to_h
      update_url = IntutrackGpsIntegration.update_url(shipx_customer_id)
      if gps_trip_id.present? && update_url.present?
        status_url = update_url.clone.concat(status_json.collect { |k,v| "?#{k}=#{CGI::escape(v.to_s)}" }.join('&')) 
        status_response = HttpSender.new(status_url).get
        if status_response.present? && status_response.code == "200"
          response_hash = JSON.parse(status_response.body).try(:first).to_h
          running = !response_hash.keys.include?("running") || ["y", "true"].include?(response_hash["running"].to_s.downcase)
          Rails.logger.info "Intu: Running state: #{running}"
        end
      end
      running
    end
  end

  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "Shipment")
    data = GeoLocation.new(company, shipment_params)
    Rails.logger.info "Intu: Received track location started #{data.mobile_number} #{data.shipment_identifier}"
    PhoneGeolocation.create!(phone_number: data.mobile_number,
                              shipment_identifier: data.shipment_identifier,
                              logged_at: data.logged_at,
                              lat: data.lat,
                              lng: data.lng,
                              event_type: data.event_type,
                              event_location: data.event_location,
                              event_location_facility_id: data.event_location_facility_id,
                              vehicle_number: data.vehicle_number,
                              recorded_by: data.recorded_by,
                              eventable_id: data.eventable_id,
                              eventable_type: data.eventable_type
                             )
    Rails.logger.info "Intu: Received track location ended #{data.mobile_number} #{data.shipment_identifier} #{data.try(:event_type)} #{data.try(:event_time)}"
  end

  def send_dispatch_event(challan)
    Dispatch.new(challan).try(:transmit)
  end

  def send_delivery_event(challan)
    Delivery.new(challan).try(:transmit)
  end

  def send_consent_request(challan)
    IntutrackGpsIntegration::Consent.new(challan).try(:transmit)
  end

  def send_update_request(challan)
    Update.new(challan).try(:transmit)
  end

  def send_gps_reached_destination_event(challan)
    ReachedDestination.new(challan).try(:transmit)
  end
end

class IntutrackGpsIntegration::GeoLocation
  attr_reader :company, :shipment

  def initialize(company, data={})
    raise APIError.new(message: "Intu: Invalid Parameters for GPS data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @shipment = data
    validate
  end

  def shipx_customer_id
    company&.shipx_customer&.id
  end

  def consignment_id
    shipment['ConsignmentId'].presence || shipment["consignment_id"].presence
  end

  def mobile_number
    TranstechHelper.normalize_phone(shipment["GPSUnitId"], false)
  end

  def shipment_identifier
    shipment["ShipmentId"]
  end

  def vehicle_number
    shipment["VehicleNumber"].presence || ""
  end

  def recorded_by
    IntutrackGpsIntegration.user_id(@eventable.try(:shipx_customer).try(:id).to_s)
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
    stop["Location_Id"].presence || "" 
  end

  def event_location
    location = stop["Location"].to_s.strip
    return location if location.present?
    if event_type == Event::VEHICLE_REACHED && event_location_facility_id.present?
      facility_name = Facility.find_by_id(event_location_facility_id).try(:full_name)
      return facility_name if facility_name.present?
    end
    return "Destination" if event_type == Event::VEHICLE_REACHED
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
    return @eventable if @eventable.present?
    @eventable = PhoneGeolocation.find_shipment_by(shipment_identifier, {driver_phone_number: mobile_number})
    if @eventable.is_a?(Manifest) && IntutrackGpsIntegration.send_consignment_details?(@eventable.try(:shipx_customer).try(:id).to_s) && consignment_id.present?
      @eventable = @eventable.lrs.find_by_id(consignment_id)
    end
    @eventable
  end

  def eventable_id
    eventable.try(:id)
  end

  def eventable_type
    return nil unless eventable.present?
    eventable.is_a?(Manifest) ? 'Manifest' : eventable.type
  end

  private

  def validate
    errors = []
    errors.push("Intu: Unknown Phone Number") unless shipment_identifier.present?
    errors.push("Intu: No coordinate information") unless lat.present? && lng.present?
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def stop
     shipment["Stop"] || {}
  end

end

class IntutrackGpsIntegration::Dispatch
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Intu: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    dispatch_url = IntutrackGpsIntegration.dispatch_url(shipx_customer_id)
    return unless dispatch_url.present?

    if driver_mobile.blank? || gps_trip_id.present?
      Rails.logger.info "Intu: not sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_trip_id}"
      return
    end

    Rails.logger.info "Intu: sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} JSON : #{json}"
    res = HttpSender.new(dispatch_url, IntutrackGpsIntegration.skip_ssl_validation(shipx_customer_id)).post_json(json)
    Rails.logger.info "Intu: received GPS Dispatch update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Intu: Unable to send dispatch data. code: #{res.code} body: #{res.body}", self) if res.blank? || raise_exception?(res)
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    consent = response_hash["consentResults"].try(:first)
    trip_id = response_hash["tripId"]
    notes = ""
    notes += "Consent Status: ( " + consent.map{ |k,v| "#{k} : #{v}" if k != "number"}.compact.join(', ') + " ) " if consent.present?
    notes += ", Trip ID: #{trip_id}" if trip_id.present?
    Challan.transaction do
      challan.create_or_update_transport_order_extension!(gps_trip_id: trip_id) if trip_id.present? && TransportOrderExtension.column_names.include?("gps_trip_id")
      generate_track_event(notes) if notes.present?
    end
    res
  end

  private 

  def json
    builder = { tel: driver_mobile, ShipmentId: gps_shipment_id, src: source, dest: destination, 
                eta_days: eta, dispatch_date: dispatch_date, vhc_number: challan.try(:number),
                drops: stops, srcname: source_name, destname: destination_name, client: client, 
                vehicle: vehicle,  vendor: vendor, eta_time: eta_time, invoice: invoice, 
                primary_customer_name: primary_customer_name }#, ping_rate:  ping_rate}
    builder.merge!(consignments: lrs_details) if IntutrackGpsIntegration.send_consignment_details?(shipx_customer_id)
    builder.to_json
  end

  def ping_rate
    ping_rate = IntutrackGpsIntegration.gps_frequency(shipx_customer_id, shipper_id)
    ping_rate = ping_rate.is_a?(Hash) ? ping_rate.select{|l| l.split('..').inject{ |s,e| s.to_i..e.to_i} === challan.geoarc_distance.to_i}.try(:values).try(:first) : ping_rate
    ping_rate.presence || IntutrackGpsIntegration::GPS_FREQUENCY
  end

  def lrs_details
    lrs = case requestable
          when Manifest then requestable.added_lrs
          when Lr then [requestable]
          else []
          end
    lrs.select(&:present?).map { |lr| lr_attributes(lr) }.compact
  end

  def lr_attributes(lr)
    return unless lr.present?
    Hash.new.tap do |h| 
      h["consignment_id"] = lr.id
      h["consignment_number"] = lr.number
      h["destination"] = lr.consignee_address_text
      h["destination_latlng"] = lr.destination_coordinate.try(:latlng)
      h["eta"] = date_diff(dispatch_date, lr.current_eta)
      h["service"] = lr.provided_service_option.try(:name)
    end
  end


  def gps_trip_id
    @gps_trip_id ||= challan.try(:transport_order_extension).try(:gps_trip_id)
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

  def generate_track_event(consent) 
      requestable.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(requestable.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => consent,
                            :creator_id => IntutrackGpsIntegration.user_id(shipx_customer_id)
                            )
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

  def source
    @source ||= [challan.origin_geo_vector.try(:lat), challan.origin_geo_vector.try(:lng)].map(&:to_s).join(",")
  end

  def destination
    @destination ||= [challan.destination_geo_vector.try(:lat), challan.destination_geo_vector.try(:lng)].map(&:to_s).join(",")
  end

  def source_name
    @source_name ||= challan.consignor_address.try(:code).presence || challan.consignor_city_and_state
  end

  def destination_name
    @destination_name ||= challan.consignee_address.try(:code).presence || challan.consignee_city_and_state
  end

  def client
    requestable.respond_to?(:shipper_name) && requestable.shipper_name.presence || challan.shipper_name
  end

  def vehicle
    challan.vehicle_number
  end

  def eta
    date_diff(challan.dispatch_date, challan.eta)  # challan.eta
  end

  def eta_time
    @eta_time ||= challan.try(:eta)
  end

  def vendor
    @vendor ||= challan.service_provider.try(:name)
  end

  def stops
    all_stops = challan.tracking_stops(true).compact
    sequence_stops = []
    all_stops.each_with_index do |stop, index| 
      curr_coordinate = coordinate_string_for(stop)
      next if curr_coordinate.blank?
      prev_stop = all_stops[index - 1].presence || {}
      prev_coordinate = coordinate_string_for(prev_stop)
      if index == 0 || stop[:stop_type] != prev_stop[:stop_type]
        sequence_stops << stop
      else
        skip = stop[:location_db_id].present? && (stop[:location_db_id] == prev_stop[:location_db_id] || curr_coordinate == prev_coordinate)
        skip ||= stop[:location_db_id].blank? && prev_stop[:location_db_id].blank? && curr_coordinate == prev_coordinate
        sequence_stops << stop unless skip
      end
    end
    sequence_stops.map { |stop| stop_attributes(stop) }.compact
  end

  def coordinate_string_for(stop)
    latlng = stop.try(:[], :coordinate).try(:latlng)
    return if latlng.blank?
    latlng.map(&:to_s).join(", ")
  end

  def stop_attributes(stop)
    return unless stop.present? && stop[:coordinate].try(:lat).present?
    Hash.new.tap do |h| 
      h["name"] = stop[:location_id].presence || [stop[:city], stop[:state]].compact.join(", ")
      h["loc"] = [stop[:coordinate].lat.to_f, stop[:coordinate].lng.to_f]
      h["eta"] = date_diff(dispatch_date, stop[:eta])
      h["type"] = my_stop_type(stop[:stop_type])
      h["Location_Id"] = stop[:location_db_id].presence || ""
    end
  end

  def my_stop_type(stop_type)
    IntutrackGpsIntegration::STOP_TYPE_MAP[stop_type] || IntutrackGpsIntegration::INTRANSIT_STOP
  end

  def date_diff(start_date, end_date)
    _start_date = start_date.to_date if start_date.present? && start_date.respond_to?(:to_date)
    _end_date = end_date.to_date if end_date.present? && end_date.respond_to?(:to_date)
    return "" if _start_date.blank? || _end_date.blank?
    (_end_date - _start_date).to_i
  end

  def dispatch_date
    challan.try(:dispatch_date)
  end

  def invoice
    if requestable.is_a?(Manifest)
      requestable.lrs.map(&:invoice_number).flatten.uniq.compact.join(', ')
    elsif requestable.respond_to?(:invoice_number)
      requestable.invoice_number
    else
      ""
    end 
  end

  def primary_customer_name
    challan.shipx_customer_name
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def shipper_id
    requestable.try(:shipper_id).presence || ""
  end

end

class IntutrackGpsIntegration::Delivery
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Intu: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    delivery_url = IntutrackGpsIntegration.delivery_url(shipx_customer_id)
    return unless delivery_url.present?

    if driver_mobile.blank?
      Rails.logger.info "Intu: not sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{gps_shipment_id}"
      return
    end
    return unless IntutrackGpsIntegration.check_running_state(challan)
    
    Rails.logger.info "Intu: sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile}"
    res = HttpSender.new(delivery_url).post_json(json)
    Rails.logger.info "Intu: received GPS Delivery update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Intu: Unable to send delivery data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def json
    builder = { end_by: "ShipmentId", ShipmentId: gps_shipment_id}
    builder.to_json
  end

  def status_json
    builder = Hash.new
    builder = {tripId: gps_trip_id}
  end

  def gps_trip_id
    @gps_trip_id ||= challan.try(:transport_order_extension).try(:gps_trip_id)
  end

  def gps_shipment_id
    @gps_shipment_id ||= requestable.try(:number)
  end

  def driver_mobile
    @driver_mobile ||= TranstechHelper.parse_mobile_number(challan.try(:driver1_mobile_number))
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

end

class IntutrackGpsIntegration::Consent
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Intu: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    consent_url = IntutrackGpsIntegration.consent_url(shipx_customer_id).clone.concat(builder.collect { |k,v| "?#{k}=#{CGI::escape(v.to_s)}" }.join('&'))
    return unless consent_url.present?

    if driver_mobile.blank?
      Rails.logger.info "Intu: can't fetch Consent: #{Time.current} #{challan.try(:id)}"
      return
    end
    Rails.logger.info "Intu: Fetching Consent: #{Time.current} #{challan.try(:id)} #{driver_mobile} #{consent_url}"
    res = HttpSender.new(consent_url).get
    Rails.logger.info "Intu: Received Consent update: #{Time.current} #{challan.try(:id)} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Intu: Unable to Recieve Consent data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    consent = JSON.parse(res.body).try(:first).is_a?(Hash) ? JSON.parse(res.body).try(:first).try(:[],"result") : JSON.parse(res.body)
    if consent["number"].present?
      raise ShipxException.new("Intu: Mobile Number Mismatch for challan: #{challan.try(:id)}. body: #{res.body}", self) if consent["number"] != driver_mobile
      notes =  "Consent Status: ( " + consent.map{ |k,v| "#{k} : #{v}" if k && v && k != "message" && k != "number" }.compact.join(', ') + " )"
    else
      notes = "Consent Status: Consent request Failed To Fetch Status"
    end
    generate_track_event(notes) if consent.present?
    res
  end

  private 

  def builder
    builder = Hash.new
    builder = { tel: driver_mobile}
  end

  def driver_mobile
    @driver_mobile ||= TranstechHelper.parse_mobile_number(challan.try(:driver1_mobile_number))
  end

  def generate_track_event(consent) 
      challan.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => consent,
                            :creator_id => IntutrackGpsIntegration.user_id(shipx_customer_id)
                            )
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

end

class IntutrackGpsIntegration::Update
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Intu: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    update_url = IntutrackGpsIntegration.update_url(shipx_customer_id)

    if driver_mobile.blank? || update_url.blank? || gps_trip_id.blank?
      Rails.logger.info "Intu: Can't Update Trip: #{Time.current} #{challan.try(:id)} #{gps_trip_id}"
      return
    end
    
    return unless IntutrackGpsIntegration.check_running_state(challan)

    Rails.logger.info "Intu: Sending Driver Change Update: #{Time.current} #{challan.try(:id)} #{driver_mobile} #{update_url}"
    res = HttpSender.new(update_url).put_json(json) 
    Rails.logger.info "Intu: Received Driver Change Update: #{Time.current} #{challan.try(:id)} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Intu: Unable to Update data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    tel = JSON.parse(res.body).to_h["changedData"]["tel"]
    notes = "Tracking Started for Updated Mobile Number: #{tel.last}"
    generate_track_event(notes) if notes.present?
    res
  end

  private 

  def json
    builder = { tel: driver_mobile, _id: gps_trip_id}
    builder.to_json
  end

  def driver_mobile
    @driver_mobile ||= TranstechHelper.parse_mobile_number(challan.try(:driver1_mobile_number))
  end

  def gps_trip_id
    @gps_trip_id ||= challan.try(:transport_order_extension).try(:gps_trip_id)
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end

  def generate_track_event(notes) 
      requestable.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(challan.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => notes,
                            :creator_id => IntutrackGpsIntegration.user_id(shipx_customer_id)
                            )
  end

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

end

class IntutrackGpsIntegration::ReachedDestination
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Intu: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    reached_destination_url = IntutrackGpsIntegration.reached_destination_url(shipx_customer_id)
    return unless reached_destination_url.present?

    if driver_mobile.blank?
      Rails.logger.info "Intu: not sending GPS Stop Tracking: #{Time.current} #{challan.try(:id)} #{gps_shipment_id}"
      return
    end
    
    return unless IntutrackGpsIntegration.check_running_state(challan)

    Rails.logger.info "Intu: sending GPS Stop Tracking: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile}"
    res = HttpSender.new(reached_destination_url).put_json(json)
    Rails.logger.info "Intu: received GPS Stop Tracking: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{driver_mobile} #{res.try(:code)} #{res.try(:body)}"
    raise ShipxException.new("Intu: Unable to send stop track data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def json
    builder = {ShipmentId: gps_shipment_id}
    builder.to_json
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

  def shipx_customer_id
    challan.shipx_customer.try(:id).to_s
  end

  def raise_exception?(res)
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

end
