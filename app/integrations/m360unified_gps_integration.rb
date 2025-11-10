class M360unifiedGpsIntegration
  DOMAIN_NAME      = 'MM/ASOBEXE'
  ORIGIN_STOP      = "P"
  DESTINATION_STOP = "D"
  WAYPOINT_STOP    = "W"
  INTRANSIT_STOP   = "H"
  STOP_TYPE_MAP    = { TransportOrder::ORIGIN_STOP => ORIGIN_STOP, 
                       TransportOrder::DESTINATION_STOP => DESTINATION_STOP, 
                       TransportOrder::WAYPOINT_STOP => WAYPOINT_STOP, 
                       TransportOrder::INTRANSIT_STOP => INTRANSIT_STOP }
  USER_NAME        = "user"
  PASSWORD         = "password"
  TOKEN            = "1001"
  EVENT_CODE       = "TGOPL"
  GPS_TYPE_FIXED   = "FIXED"
  GPS_TYPE_SIM     = "SIM"
  GPS_FREQUENCY    = 3600
  STOP_FLAG        = "STOP"

  DEFAULT_FACILITY_RADIUS = 500
  DEFAULT_WAYPOINT_RADIUS = 5000
  SHIPPER_FACILITY_RADIUS = 5000
  SHIPPER_IDS = [489048]

  attr_reader :company, :user

  class << self
    def gps_params
      @gps_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :m360unified_portal) || {}
    end
  
    def dispatch_url
      dispatch_url = gps_params[:dispatch_url]
      Rails.logger.warn("No url specified for unified portal dispatch") unless dispatch_url.present?
      dispatch_url
    end

    def delivery_url
      delivery_url = gps_params[:delivery_url]
      Rails.logger.warn("No url specified for unified portal delivery") unless delivery_url.present?
      delivery_url
    end
  
    def skip_ssl_validation
      gps_params[:skip_ssl_validation].nil? ? true : gps_params[:skip_ssl_validation].present?
    end

    def dispatch_user
      gps_params[:username].presence || M360unifiedGpsIntegration::USER_NAME
    end

    def dispatch_password
      gps_params[:password].presence || M360unifiedGpsIntegration::PASSWORD
    end

    def dispatch_token
      gps_params[:dispatch_token].presence || M360unifiedGpsIntegration::TOKEN
    end

#    def default_facility_radius
#      gps_params[:default_facility_radius].presence || M360unifiedGpsIntegration::DEFAULT_FACILITY_RADIUS
#    end
    def default_facility_radius(shipper_id=-999)
      if M360unifiedGpsIntegration::SHIPPER_IDS.include?(shipper_id)
        M360unifiedGpsIntegration::SHIPPER_FACILITY_RADIUS
      else
        gps_params[:default_facility_radius].presence || M360unifiedGpsIntegration::DEFAULT_FACILITY_RADIUS
      end
    end

    def default_waypoint_radius
      gps_params[:default_waypoint_radius].presence || M360unifiedGpsIntegration::DEFAULT_WAYPOINT_RADIUS
    end

    def gps_frequency(shipper_id=-999)
      return M360unifiedGpsIntegration::GPS_FREQUENCY if gps_params[:frequency_by_shipper].blank?
      gps_params[:frequency_by_shipper][shipper_id.to_s.to_sym].presence || M360unifiedGpsIntegration::GPS_FREQUENCY
    end

    def send_delivery_lrs_for(company_id=-999)
      return false if gps_params[:send_delivery_lrs].blank?
      gps_params[:send_delivery_lrs][company_id.to_s.to_sym].presence || false
    end

  end
    
  def initialize(company)
    @company = company
  end

  def record_location(params)
    Rails.logger.error("inside record location params #{params.inspect}")
    shipment_params = params.try(:[], "TransmissionDetails").try(:[], "Shipment")
    Rails.logger.error("inside record shipment_params #{shipment_params.inspect}")
    data = GeoLocation.new(company, shipment_params)
    PhoneGeolocation.create!(gps_device_id: data.gps_device_id,
                              gps_device_identifier: data.gps_identifier,
                              shipment_identifier: data.shipment_identifier,
                              logged_at: data.logged_at,
                              lat: data.lat,
                              lng: data.lng,
                              event_type: data.event_type,
                              event_location: data.event_location,
                              event_location_facility_code: data.event_location_facility_code,
                              vehicle_number: data.vehicle_number,
                              vehicle_service_provider_code: data.vehicle_service_provider_code,
                              eventable_id: data.eventable_id,
                              eventable_type: data.eventable_type
                             )
  end


  def send_dispatch_event(challan)
    Dispatch.new(challan).try(:transmit)
  end

  def send_delivery_event(challan)
    Delivery.new(challan).try(:transmit)
  end

end

class M360unifiedGpsIntegration::GeoLocation
  attr_reader :company, :shipment

  def initialize(company, data={})
    raise APIError.new(message: "UNIFIED: Invalid Parameters for GPS data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @shipment = data
    @gps_details = data["GPSDetails"] || {}
    validate
  end

  def gps_device_id
    return @gps_device_id if @gps_device_id.present?
    gps_vendors = company.vendors.where(gps_integration_class: ['M360Unified', 'M360intutrack'], code: gps_vendor_code).map(&:id)
    query = GpsDevice.where(identifier: gps_identifier)
    query = query.where(service_provider_id: gps_vendors)
    @gps_device_id = query.select(:id).map(&:id).first
  end

  def shipment_identifier
    shipment["Shipment_Id"]
  end

  def logged_at
    event_time.present? && Time.zone.parse(event_time) || Time.zone.now
  end

  def lat
    stop.try(:[], "Latitude")
  end

  def lng
    stop.try(:[], "Longitude")
  end

  def event_type
    case
    when enroute_update? then Event::IN_TRANSIT
    when way_point? then Event::IN_TRANSIT
    when vehicle_left? then Event::VEHICLE_LEFT
    when reached_destination? then Event::REACHED_DESTINATION
    else Event::VEHICLE_REACHED
    end
  end

  def event_location_facility_code
    stop_location_id unless enroute_update?
  end

  def event_location
    stop_location_id
  end

  def eventable
    return nil if shipment_identifier.blank?
    @eventable ||= PhoneGeolocation.find_shipment_by(shipment_identifier, {gps_identifier: gps_identifier, service_provider_code: vehicle_service_provider_code, vehicle_number: vehicle_number})
  end

  def eventable_id
    eventable.try(:id)
  end

  def eventable_type
    return nil unless eventable.present?
    eventable.is_a?(Manifest) ? 'Manifest' : eventable.type
  end

  def vehicle_service_provider_code
    equipment.try(:[], "ServiceProviderAliasValue")
  end

  def vehicle_number
    equipment.try(:[], "Equipment_Id")
  end

  def gps_identifier
    @gps_details["GPSUnitID"] || shipment["GPSUnitID"]
  end

  def gps_vendor_code
    @gps_details["GPSVendor"]
  end

  private

  def validate
    errors = []
    #errors.push("UNIFIED: Invalid Domain Name") unless shipment["Domain_Name"] == M360unifiedGpsIntegration::DOMAIN_NAME
    errors.push("UNIFIED: Unknown GPS device") unless gps_device_id.present?
    errors.push("UNIFIED: No stop informatioon") unless stop.present?

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def equipment
    @equipment ||= shipment["Equipment"]
  end

  def event
    @event ||= shipment["Events"].try(:[], "Event")
  end

  def event_time
    event.try(:[], "EventDateTime")
  end

  def event_code
    event.try(:[], "EventCode")
  end

  def enroute_update?
    event_code == 'En-Route'
  end
  
  def vehicle_left?
    event_code.present? && event_code.downcase == 'vehicle left'
  end

  def reached_destination?
    event_code.present? && event_code.downcase == 'reached destination'
  end

  def stop
    @stop ||= shipment["Stops"].try(:[], "Stop")
  end

  def stop_type
    stop.try(:[], "StopType").to_s.strip
  end

  def way_point?
    stop_type.present? && stop_type == M360unifiedGpsIntegration::WAYPOINT_STOP
  end

  def stop_location_id
    stop.try(:[], "Location_Id")
  end
end

class M360unifiedGpsIntegration::Dispatch
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "UNIFIED: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    dispatch_url = M360unifiedGpsIntegration.dispatch_url
    return unless dispatch_url.present?
    Rails.logger.info "UNIFIED: sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{gps_vendor_code}"
    res = HttpSender.new(dispatch_url, M360unifiedGpsIntegration.skip_ssl_validation).post_xml(xml, {'username' => M360unifiedGpsIntegration.dispatch_user, 'password' => M360unifiedGpsIntegration.dispatch_password})

    Rails.logger.info "UNIFIED: received GPS Dispatch update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{gps_vendor_code} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("UNIFIED: Unable to send dispatch data. code: #{res.code} body: #{res.body} vendor: #{gps_vendor_code}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Transmission {
        xml.TransmissionHeader {
          xml.UserName M360unifiedGpsIntegration.dispatch_user
          xml.Password M360unifiedGpsIntegration.dispatch_password
          xml.Token M360unifiedGpsIntegration.dispatch_token
        }
        xml.TransmissionDetails {
          xml.Shipment {
            xml.Domain_Name @challan.shipper.try(:code).to_s.gsub("&", "")
            xml.Shipment_Id gps_shipment_id
            xml.RouteName lane_name
            xml.Equipment {
              xml.Equipment_Id vehicle_number
              xml.ServiceProviderAliasValue vehicle_service_provider_code
              xml.DriverName driver_name
              xml.DriverMobileNo driver_mobile
            }
            xml.Events {
              xml.Event {
                xml.EventCode M360unifiedGpsIntegration::EVENT_CODE
                xml.EventDateTime format_time(dispatch_time)
              }
            }
            xml.Stops {
              stops.compact.each do |stop|
                _lrs = drop_lrs(stop)
                _lrs = Lr.where(number: requestable.try(:number)) if _lrs.blank? && requestable.is_a?(Lr)
		xml.Stop {
                  xml.Location_Id stop["StopType"]!="W" ? (stop["Location_db_Id"].present? ? stop["Location_db_Id"] : stop["city_state"]) : stop["city_state"]
                  xml.StopType stop["StopType"]
                  xml.StopSequence stop["Sequence"]
                  xml.Latitude stop["Latitude"]
                  xml.Longitude stop["Longitude"]
                  xml.GeoFenceRadius stop["Geo_Fence_Radius"]
                  #xml.Planned_Arrival_Date stop["Planned_Arrival_Date"]
                  xml.PlannedDepartureDate stop["Planned_Departure_Date"]
                  # xml.ETA stop["ETA"]
                  if _lrs.present?
                    xml.CustomerLRDetails {
                      _lrs.each do |lr|
                        xml.CustomerLRDetail {
                          xml.LrNumber lr.number
                          xml.Customer_ID lr.shipper_code
                          xml.Customer_Name lr.shipper_name
                          xml.Customer_Location lr.consignee_address.try(:city).presence || lr.consignee_city
                        }
                      end
                    }
                  end
                }
              end 
            }
            xml.GPSDetails {
              xml.GPSType gps_type
              xml.GPSFrequency M360unifiedGpsIntegration.gps_frequency(shipper_id)
              xml.GPSUnitID gps_device_id
              xml.GPSVendor gps_vendor_code
            }
          }
        }
      }
    end
    builder.to_xml
  end

  def delivery_lrs
    return @delivery_lrs unless @delivery_lrs.nil?
    @delivery_lrs = []
    @delivery_lrs = requestable.lrs if M360unifiedGpsIntegration.send_delivery_lrs_for(challan.shipx_customer_id) && requestable.is_a?(Manifest) && requestable.delivery?
    @delivery_lrs
  end

  def delivery_lrs_by_consignee
    @delivery_lrs_by_consignee ||= delivery_lrs.select(&:consignee_address_id).group_by(&:consignee_address_id)
  end

  def delivery_lrs_by_lat_lng
    @delivery_lrs_by_lat_lng ||= delivery_lrs.reject(&:consignee_address_id).group_by{|lr| c = lr.destination_coordinate; [c&.lat.to_f.round(5), c&.lng.to_f.round(5)]}
  end

  def drop_lrs(stop)
    return [] unless delivery_lrs.present?
    if stop["Location_db_Id"].present?
      stop_lrs = delivery_lrs_by_consignee[stop["Location_db_Id"]].presence || []
    else
      stop_lrs = delivery_lrs_by_lat_lng[[stop["Latitude"].to_f.round(5), stop["Longitude"].to_f.round(5)]].presence || []
    end
  end

  def raise_exception?(res)
    return true unless res.try(:code).to_s.strip == "200"
    success_msg = Nokogiri::XML(res.body) if res.try(:body).present?
    _code = success_msg.xpath('//response/statusCode').try(:text) if success_msg.present?
    _code.blank? || _code.to_s.strip != "200"
  end

  def gps_shipment_id
    requestable.try(:number)
  end

  def gps_device_id
    @gps_device_id ||= sim_based? ? driver_mobile : challan.gps_identifier
  end

  def sim_based?
    @sim_based ||= challan.gps_device&.sim_based?
  end

  def gps_type
    @gps_type ||= sim_based? ? M360unifiedGpsIntegration::GPS_TYPE_SIM : M360unifiedGpsIntegration::GPS_TYPE_FIXED
  end

  def gps_vendor_code
    @gps_vendor_code||= challan.gps_device.try(:service_provider_code)
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end

  def vehicle_number
    challan.vehicle_number
  end

  def lane_name
    _name = case requestable
            when Manifest then trip_lane
            when Lr then "FTL Consignment Trip"
            else challan.service_lane.try(:name)
            end
    _name.presence || "No Lane"
  end

  def trip_lane
    lane_type = requestable.pickup? ? "P" : ""
    lane_type += requestable.line_haul? ? (lane_type.present? ? " & L" : "L") : ""
    lane_type += requestable.delivery? ? (lane_type.present? ? " & D" : "D") : ""
    lane_type.present? ? (lane_type + " | " + requestable.lane.try(:name)) : requestable.lane.try(:name)
  end

  def vehicle_service_provider_code
    "#{challan.service_provider.try(:name)} |#{challan.service_provider.try(:code)}"
  end

  def driver_name
    challan.driver1_name
  end

  def driver_mobile
    TranstechHelper.parse_mobile_number(challan.driver1_mobile_number)
  end

  def dispatch_time
    requestable.respond_to?(:dispatch_time) && requestable.dispatch_time || challan.dispatch_date || challan.challan_vehicle_assigned_date_via_api
  end

  def format_time(t)
    t.try(:strftime, '%Y%m%d%H%M%S')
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
      h["Location_Id"] = stop[:location_id].try(:[], 0..499)
      h["StopType"] = my_stop_type(stop[:stop_type])
      h["Sequence"] = seq
      h["Latitude"] = stop[:coordinate].try(:lat)
      h["Longitude"] = stop[:coordinate].try(:lng)
      h["ETA"] = format_time(stop[:eta])
      h["Geo_Fence_Radius"] = geo_fence_radius(stop)
      h["Planned_Arrival_Date"] = format_time(stop[:planned_arrival_date])
      h["Planned_Departure_Date"] = format_time(stop[:planned_departure_date])
      h["city_state"] = "#{stop[:city]}, #{stop[:state]}"
      h["Location_db_Id"] = stop[:location_db_id]
    end
  end

  def my_stop_type(stop_type)
    M360unifiedGpsIntegration::STOP_TYPE_MAP[stop_type] || M360unifiedGpsIntegration::INTRANSIT_STOP
  end

  def geo_fence_radius(stop)
    return stop[:geo_fence_radius] if stop[:geo_fence_radius].to_i > 0
    stop[:stop_type] == TransportOrder::WAYPOINT_STOP ? M360unifiedGpsIntegration.default_waypoint_radius : M360unifiedGpsIntegration.default_facility_radius(shipper_id)
  end

  def shipper_id
    requestable.try(:shipper_id).presence || ""
  end
end

class M360unifiedGpsIntegration::Delivery
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "UNIFIED: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    delivery_url = M360unifiedGpsIntegration.delivery_url
    return unless delivery_url.present?

    Rails.logger.info "UNIFIED: sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{gps_vendor_code}"
    res = HttpSender.new(delivery_url, M360unifiedGpsIntegration.skip_ssl_validation).post_xml(xml, {'username' => M360unifiedGpsIntegration.dispatch_user, 'password' => M360unifiedGpsIntegration.dispatch_password})

    Rails.logger.info "UNIFIED: received GPS Delivery update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{gps_vendor_code} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("UNIFIED: Unable to send delivery data. code: #{res.code} body: #{res.body} vendor: #{gps_vendor_code}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Transmission {
        xml.TransmissionHeader {
          xml.UserName M360unifiedGpsIntegration.dispatch_user
          xml.Password M360unifiedGpsIntegration.dispatch_password
          xml.Token M360unifiedGpsIntegration.dispatch_token
        }
        xml.TransmissionDetails {
          xml.Shipment {
            xml.Domain_Name M360unifiedGpsIntegration::DOMAIN_NAME
            xml.Shipment_Id gps_shipment_id
            xml.RouteName lane_name
            xml.Equipment {
              xml.Equipment_Id vehicle_number
              xml.ServiceProviderAliasValue vehicle_service_provider_code
              xml.DriverName driver_name
              xml.DriverMobileNo driver_mobile
            }
            xml.Events {
              xml.Event {
                xml.EventCode M360unifiedGpsIntegration::EVENT_CODE
                xml.EventDateTime format_time(delivery_time)
              }
            }
            xml.GPSDetails {
              xml.GPSType gps_type
              xml.GPSFrequency M360unifiedGpsIntegration.gps_frequency(shipper_id)
              xml.GPSUnitID gps_device_id
              xml.GPSVendor gps_vendor_code
            }
            xml.StopFlag M360unifiedGpsIntegration::STOP_FLAG
            #xml.EndDate format_time(delivery_time)
          }
        }
      }
    end
    builder.to_xml
  end

  def driver_name
    challan.driver1_name
  end

  def driver_mobile
    TranstechHelper.parse_mobile_number(challan.driver1_mobile_number)
  end

  def lane_name
    _name = case requestable
            when Manifest then requestable.lane.try(:name)
            when Lr then "FTL Consignment Trip"
            else challan.service_lane.try(:name)
            end
    _name.presence || "No Lane"
  end

  def gps_vendor_code
    @gps_vendor_code ||= challan.gps_device.try(:service_provider_code)
  end

  def raise_exception?(res)
    return true unless res.try(:code).to_s.strip == "200"
    success_msg = Nokogiri::XML(res.body) if res.try(:body).present?
    _code = success_msg.xpath('//response/statusCode').try(:text) if success_msg.present?
    _code.blank? || _code.to_s.strip != "200"
  end

  def gps_shipment_id
    requestable.try(:number)
  end

  def gps_device_id
    @gps_device_id ||= sim_based? ? driver_mobile : challan.gps_identifier
  end

  def sim_based?
    @sim_based ||= challan.gps_device&.sim_based?
  end

  def gps_type
    @gps_type ||= sim_based? ? M360unifiedGpsIntegration::GPS_TYPE_SIM : M360unifiedGpsIntegration::GPS_TYPE_FIXED
  end

  def requestable
    return @requestable if @requestable.present?
    _req = challan.requestable_for_billing.presence || challan.requestable
    @requestable = _req.is_a?(VehicleOrder) ? _req.requestable : _req
  end

  def vehicle_number
    challan.vehicle_number
  end

  def vehicle_service_provider_code
    "#{challan.service_provider.try(:name)} |#{challan.service_provider.try(:code)}"
  end

  def delivery_time
    challan.delivered_at
  end

  def format_time(t)
    t.try(:strftime, '%Y%m%d%H%M%S')
  end

  def shipper_id
    requestable.try(:shipper_id).presence || ""
  end
end

