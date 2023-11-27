class LoginextGpsIntegration
  DOMAIN_NAME = 'myCargo360'
  ORIGIN_STOP = "P"
  DESTINATION_STOP = "D"
  WAYPOINT_STOP = "W"
  INTRANSIT_STOP = "H"
  STOP_TYPE_MAP = { TransportOrder::ORIGIN_STOP => ORIGIN_STOP, 
                    TransportOrder::DESTINATION_STOP => DESTINATION_STOP, 
                    TransportOrder::WAYPOINT_STOP => WAYPOINT_STOP, 
                    TransportOrder::INTRANSIT_STOP => INTRANSIT_STOP }
  USER_NAME = "user"
  PASSWORD = "password"
  TOKEN = "token"

  DEFAULT_FACILITY_RADIUS = 500
  DEFAULT_WAYPOINT_RADIUS = 5000

  attr_reader :company, :user

  class << self
    def gps_params
      @gps_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :loginext) || {}
    end
  
    def dispatch_url
      dispatch_url = gps_params[:dispatch_url]
      Rails.logger.warn("LN: No url specified for loginext dispatch") unless dispatch_url.present?
      dispatch_url
    end

    def delivery_url
      delivery_url = gps_params[:delivery_url]
      Rails.logger.warn("LN: No url specified for loginext delivery") unless delivery_url.present?
      delivery_url
    end
  
    def skip_ssl_validation
      gps_params[:skip_ssl_validation].nil? ? true : gps_params[:skip_ssl_validation].present?
    end

    def dispatch_user
      gps_params[:dispatch_user].presence || LoginextGpsIntegration::USER_NAME
    end

    def dispatch_password
      gps_params[:dispatch_password].presence || LoginextGpsIntegration::PASSWORD
    end

    def dispatch_token
      gps_params[:dispatch_token].presence || LoginextGpsIntegration::TOKEN
    end

    def default_facility_radius
      gps_params[:default_facility_radius].presence || LoginextGpsIntegration::DEFAULT_FACILITY_RADIUS
    end

    def default_waypoint_radius
      gps_params[:default_waypoint_radius].presence || LoginextGpsIntegration::DEFAULT_WAYPOINT_RADIUS
    end
  end
    
  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "TransmissionDetails").try(:[], "Shipment")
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

class LoginextGpsIntegration::GeoLocation
  attr_reader :company, :shipment

  def initialize(company, data={})
    raise APIError.new(message: "LN: Invalid Parameters for GPS data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @shipment = data
    validate
  end

  def gps_device_id
    @gps_device_id ||= company.gps_devices.where(identifier: gps_identifier).select(:id).map(&:id).first if gps_identifier.present?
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
    shipment["GPSUnitID"]
  end

  private

  def validate
    errors = []
    errors.push("LN: Invalid Domain Name") unless shipment["Domain_Name"] == LoginextGpsIntegration::DOMAIN_NAME
    errors.push("LN: Unknown GPS device") unless gps_device_id.present?
    errors.push("LN: No stop informatioon") unless stop.present?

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
    event_code == 'Vehicle Left'
  end

  def stop
    @stop ||= shipment["Stops"].try(:[], "Stop")
  end

  def stop_type
    stop.try(:[], "StopType").to_s.strip
  end

  def way_point?
    stop_type.present? && stop_type == LoginextGpsIntegration::WAYPOINT_STOP
  end

  def stop_location_id
    stop.try(:[], "Location_Id")
  end
end

class LoginextGpsIntegration::Dispatch
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "LN: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    dispatch_url = LoginextGpsIntegration.dispatch_url
    return unless dispatch_url.present?
    Rails.logger.info "LN: sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id}"
    res = HttpSender.new(dispatch_url, LoginextGpsIntegration.skip_ssl_validation).post_text(xml, {'username' => LoginextGpsIntegration.dispatch_user, 'password' => LoginextGpsIntegration.dispatch_password})
    Rails.logger.info "LN: received GPS Dispatch update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("LN: Unable to send dispatch data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Transmission {
        xml.TransmissionHeader {
          xml.UserName LoginextGpsIntegration.dispatch_user
          xml.Password LoginextGpsIntegration.dispatch_password
          xml.Token LoginextGpsIntegration.dispatch_token
        }
        xml.TransmissionDetails {
          xml.Shipment {
            xml.Domain_Name LoginextGpsIntegration::DOMAIN_NAME
            xml.Shipment_Id gps_shipment_id
            xml.Route_Name lane_name
            xml.Equipment {
              xml.Equipment_Id vehicle_number
              xml.Equipment_Type vehicle_type
              xml.Customer_Trip_Ref requestable_reference_number
              xml.ServiceProviderAliasValue vehicle_service_provider_code
              xml.Driver_name driver_name
              xml.Driver_Mobile_No driver_mobile
              xml.Driver_License_No driver_license_number
            }
            xml.Events {
              xml.Event_ {
                xml.EventCode "Dispatched"
                xml.EventDateTime format_time(dispatch_time)
              }
            }
            xml.Stops {
              stops.compact.each do |stop|
                xml.Stop {
                  xml.Location_Id stop["Location_Id"]
                  xml.StopType stop["StopType"]
                  xml.Sequence stop["Sequence"]
                  xml.Latitude stop["Latitude"]
                  xml.Longitude stop["Longitude"]
                  xml.Radius_Metres stop["Geo_Fence_Radius"]
                  xml.Planned_Arrival_Date stop["Planned_Arrival_Date"]
                  xml.Planned_Departure_Date stop["Planned_Departure_Date"]
                  xml.ETA stop["ETA"]
                }
              end 
            }
            xml.GPSUnitID gps_device_id
          }
        }
      }
    end
    builder.to_xml
  end

  def raise_exception?(res)
    !["200","201"].include?(res.try(:code))
#    return true if res.try(:body).blank?
#    body_code = JSON.parse(res.body)['status']
#    return true if body_code.blank?
#    code = [res.try(:code), body_code].flatten.compact.map{|c| c.try(:to_s).try(:strip)}.uniq
#    allowed_codes = ["200", "201"]
#    (code - allowed_codes).present?
  end

  def gps_shipment_id
    requestable.is_a?(Manifest) ? requestable.number : challan.number
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  def requestable
    @requestable ||= challan.requestable_for_billing.presence || challan.requestable
  end

  def vehicle_number
    challan.vehicle_number
  end

  def vehicle_type
    challan.try(:truck_category).try(:name)
  end

  def lane_name
    (requestable_lane.presence || challan.service_lane).try(:name)
  
  end

  def requestable_lane
    case requestable
    when Manifest then requestable.lane
    when Lr then requestable.service_lane
    else nil
    end
  end

  def requestable_reference_number
    case requestable
    when Manifest then requestable.reference_number
    when Lr then requestable.ref1
    else nil
    end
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

  def driver_license_number
    challan.driver1_license_number
  end

  def dispatch_time
    requestable.respond_to?(:dispatch_time) && requestable.dispatch_time || challan.dispatch_date
  end

  def format_time(t)
    t.try(:strftime, '%Y%m%d%H%M%S')
  end

  def stops
    sequence = 0
    challan.tracking_stops(true).compact.map do |stop|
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
    end
  end

  def my_stop_type(stop_type)
    LoginextGpsIntegration::STOP_TYPE_MAP[stop_type] || LoginextGpsIntegration::INTRANSIT_STOP
  end

  def geo_fence_radius(stop)
    return stop[:geo_fence_radius] if stop[:geo_fence_radius].to_i > 0
    stop[:stop_type] == TransportOrder::WAYPOINT_STOP ? LoginextGpsIntegration.default_waypoint_radius : LoginextGpsIntegration.default_facility_radius
  end
end

class LoginextGpsIntegration::Delivery
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "LN: Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def transmit
    delivery_url = LoginextGpsIntegration.delivery_url
    return unless delivery_url.present?

    Rails.logger.info "LN: sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id}"
    res = HttpSender.new(delivery_url, LoginextGpsIntegration.skip_ssl_validation).post_xml(xml, {'username' => LoginextGpsIntegration.dispatch_user, 'password' => LoginextGpsIntegration.dispatch_password})
    Rails.logger.info "LN: received GPS Delivery update: #{Time.current} #{challan.try(:id)} #{gps_shipment_id} #{gps_device_id} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("LN: Unable to send delivery data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res)
    res
  end

  private 

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Transmission {
        xml.TransmissionDetails {
          xml.Shipment {
            xml.Domain_Name LoginextGpsIntegration::DOMAIN_NAME
            xml.Shipment_Id gps_shipment_id
            xml.Equipment {
              xml.Equipment_Id vehicle_number
              xml.ServiceProviderAliasValue vehicle_service_provider_code
              xml.GPSUnitID gps_device_id
            }
            xml.EndDate format_time(delivery_time)
          }
        }
      }
    end
    builder.to_xml
  end

  def raise_exception?(res)
    !["200","201"].include?(res.try(:code))
#    return true if res.try(:body).blank?    
#    body_code = JSON.parse(res.body)['status']
#    return true if body_code.blank?
#    code = [res.try(:code), body_code].flatten.compact.map{|c| c.try(:to_s).try(:strip)}.uniq
#    allowed_codes = ["200", "201"]
#    (code - allowed_codes).present?
  end

  def gps_shipment_id
    requestable.is_a?(Manifest) ? requestable.number : challan.number
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  def requestable
    @requestable ||= challan.requestable_for_billing.presence || challan.requestable
  end

  def vehicle_number
    challan.vehicle_number
  end

  def vehicle_type
    challan.try(:truck_category).try(:name)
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
end

