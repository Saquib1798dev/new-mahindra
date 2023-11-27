class TracerGpsIntegration
  USER_NAME = "test_admin"
  PASSWORD = "admin123"

  DISPATCH_API = "TripOpen"
  DELIVERY_API = "TripClose"

  ORIGIN_STOP = "O"
  DESTINATION_STOP = "D"
  WAYPOINT_STOP = "W"
  INTRANSIT_STOP = "H"
  STOP_TYPE_MAP = { TransportOrder::ORIGIN_STOP => ORIGIN_STOP, 
                    TransportOrder::DESTINATION_STOP => DESTINATION_STOP, 
                    TransportOrder::WAYPOINT_STOP => WAYPOINT_STOP, 
                    TransportOrder::INTRANSIT_STOP => INTRANSIT_STOP }
  attr_reader :company, :user

  class << self
    def gps_params
      @gps_params ||= defined?(GPS_INTEGRATION_PARAMS) && GPS_INTEGRATION_PARAMS.try(:[], :tracer) || {}
    end
  
    def dispatch_url
      dispatch_url = gps_params[:dispatch_url]
      Rails.logger.warn("No url specified for telematics dispatch") unless dispatch_url.present?
      dispatch_url
    end

    def delivery_url
      delivery_url = gps_params[:delivery_url]
      Rails.logger.warn("No url specified for telematics delivery") unless delivery_url.present?
      delivery_url
    end
  
    def skip_ssl_validation
      gps_params[:skip_ssl_validation].nil? ? true : gps_params[:skip_ssl_validation].present?
    end

    def user
      gps_params[:user].presence || TracerGpsIntegration::USER_NAME
    end

    def password
      gps_params[:password].presence || TracerGpsIntegration::PASSWORD
    end

    def dispatch_api_name
      gps_params[:dispatch_api].presence || TracerGpsIntegration::DISPATCH_API
    end

    def delivery_api_name
      gps_params[:delivery_api].presence || TracerGpsIntegration::DELIVERY_API
    end
  end
    
  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "Shipment")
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
                              event_location_facility_id: data.event_location_facility_id.presence,
                              vehicle_number: data.vehicle_number,
                              vehicle_service_provider_code: data.vehicle_service_provider_code,
                              temperature: data.temperature
                             )
  end


  def send_dispatch_event(challan)
    dispatch_url = TracerGpsIntegration.dispatch_url
    if dispatch_url.blank?
      Rails.logger.info "Cannot send gps dispatch. Dispatch URL is empty"
      return
    end

    dispatcher = Dispatch.new(challan)
    data = dispatcher.try(:xml)

    Rails.logger.info "sending GPS Dispatch: #{Time.current} #{challan.try(:id)} #{dispatcher.try(:gps_shipment_id)} #{dispatcher.try(:gps_device_id)}"
    res = HttpSender.new(dispatch_url, TracerGpsIntegration.skip_ssl_validation).post_text(data) if data.present?
    Rails.logger.info "received GPS Dispatch update: #{Time.current} #{challan.try(:id)} #{dispatcher.try(:gps_shipment_id)} #{dispatcher.try(:gps_device_id)} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("Unable to send dispatch data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res, "dispatch")
    res
  end

  def send_delivery_event(challan)
    delivery_url = TracerGpsIntegration.delivery_url
    if delivery_url.blank?
      Rails.logger.info "Cannot send gps delivery. Delivery URL is empty"
      return
    end

    deliverer = Delivery.new(challan)
    data = deliverer.try(:xml)

    Rails.logger.info "sending GPS Delivery: #{Time.current} #{challan.try(:id)} #{deliverer.try(:gps_shipment_id)} #{deliverer.try(:gps_device_id)}"
    res = HttpSender.new(delivery_url, TracerGpsIntegration.skip_ssl_validation).post_text(data) if data.present?
    Rails.logger.info "received GPS Delivery update: #{Time.current} #{challan.try(:id)} #{deliverer.try(:gps_shipment_id)} #{deliverer.try(:gps_device_id)} #{res.try(:code)} #{res.try(:body)}"

    raise ShipxException.new("Unable to send delivery data. code: #{res.code} body: #{res.body}", self) if res.present? && raise_exception?(res, "delivery")
    process_delivery_response(res)
  end

  def process_delivery_response(res)
    response_body = res.try(:body).try(:to_s).try(:strip)
    xml = TranstechHelper.convert_to_xml(response_body) if response_body.present?
    unless xml.present?
      Rails.logger.error("Unable to process delivery response: #{e.inspect}")
      raise ShipxException.new("Unable to process delivery response: body: #{res.body}", self)
    end

    Hash.new.tap do |out|
      out[:trip_distance] = xml.xpath("//Shipment/TripDistance").map(&:text).first.to_f.round(3)
    end
  end

  def raise_exception?(res, type="dispatch")
    code = res.try(:code).try(:to_s).try(:strip)
    allowed_codes = ["200"]
    !allowed_codes.include?(code)
  end

end

class TracerGpsIntegration::GeoLocation
  attr_reader :company, :shipment

  def initialize(company, data={})
    raise APIError.new(message: "Invalid Parameters for GPS data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @shipment = data
    validate
  end

  def gps_device_id
    @gps_device_id ||= company.gps_devices.where(identifier: gps_identifier).select(:id).map(&:id).first if gps_identifier.present?
  end

  def shipment_identifier
    shipment["ShipmentId"]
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

  def temperature
    stop.try(:[], "Temperature")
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

  def event_location_facility_id
    stop_location_db_id.try(:strip) unless enroute_update? || way_point?
  end


  def event_location
    stop_location_id.try(:strip)
  end

  def vehicle_service_provider_code
    shipment["VehicleProviderCode"]
  end

  def vehicle_number
    shipment["VehicleNumber"]
  end

  def gps_identifier
    shipment["GPSUnitId"]
  end

  private

  def validate
    errors = []
    errors.push("Unknown GPS device") unless gps_device_id.present?
    errors.push("No stop informatioon") unless stop.present?

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def event_time
    shipment["EventTime"]
  end

  def event_code
    shipment["Event"]
  end

  def enroute_update?
    event_code == 'IN_TRANSIT'
  end
  
  def vehicle_left?
    event_code == 'VEHICLE_LEFT'
  end

  def stop
    @stop ||= shipment["Stop"]
  end

  def stop_type
    stop.try(:[], "StopType").strip
  end

  def way_point?
    stop_type.present? && stop_type == TracerGpsIntegration::WAYPOINT_STOP
  end

  def stop_location_id
    stop.try(:[], "Location")
  end

  def stop_location_db_id
    stop.try(:[], "StopLocationId")
  end
end

class TracerGpsIntegration::Dispatch
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Shipment {
        xml.PAR("USERNAME" => TracerGpsIntegration.user, "PASSWORD" => TracerGpsIntegration.password)
        xml.REQ("NAME" => TracerGpsIntegration.dispatch_api_name)
        xml.GPSUnitId gps_device_id
        xml.ShipmentId gps_shipment_id
        xml.VehicleNumber vehicle_number
        xml.VehicleProviderCode vehicle_service_provider_code
        xml.DriverName driver_name
        xml.DriverMobileNo driver_mobile
        xml.DispatchTime format_time(dispatch_time)
        xml.Stops {
          stops.compact.each do |stop|
            xml.Stop {
              xml.Location stop["Location"]
              xml.StopLocationId stop["StopLocationId"]
              xml.StopType stop["StopType"]
              xml.Sequence stop["Sequence"]
              xml.Latitude stop["Latitude"]
              xml.Longitude stop["Longitude"]
              xml.ETA stop["ETA"]
            }
          end 
        }
      }
    end
    builder.to_xml
  end

  def gps_shipment_id
    requestable.is_a?(Manifest) ? requestable.number : challan.number
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  private 
  def requestable
    @requestable ||= challan.requestable_for_billing.presence || challan.requestable
  end

  def vehicle_number
    challan.vehicle_number
  end

  def vehicle_service_provider_code
    challan.service_provider.try(:code)
  end

  def driver_name
    challan.driver1_name
  end

  def driver_mobile
    challan.driver1_mobile_number
  end

  def dispatch_time
    requestable.respond_to?(:dispatch_time) && requestable.dispatch_time || challan.dispatch_date
  end

  def format_time(t)
    t.try(:strftime, '%Y-%m-%dT%H:%M:%S%:z')
  end

  def stops
    sequence = 0
    challan.tracking_stops.compact.map do |stop|
      stop_attributes(stop, sequence+=1) if stop.present? && stop[:coordinate].try(:lat).present?
    end.compact
  end

  def stop_attributes(stop, seq)
    return unless stop.present? && stop[:coordinate].try(:lat).present?
    Hash.new.tap do |h|
      h["Location"] = stop[:location_id].try(:[], 0..499)
      h["StopLocationId"] = stop[:location_db_id]
      h["StopType"] = my_stop_type(stop[:stop_type])
      h["Sequence"] = seq
      h["Latitude"] = stop[:coordinate].try(:lat)
      h["Longitude"] = stop[:coordinate].try(:lng)
      h["ETA"] = format_time(stop[:eta])
    end
  end

  def my_stop_type(stop_type)
    TracerGpsIntegration::STOP_TYPE_MAP[stop_type] || TracerGpsIntegration::INTRANSIT_STOP
  end
end

class TracerGpsIntegration::Delivery
  attr_accessor :challan

  def initialize(_challan)
    @challan = _challan
    raise APIError.new(message: "Invalid Challan", status: APIError::RecordInvalid, code: "API00002") unless challan.present?
  end

  def xml
    builder = Nokogiri::XML::Builder.new do |xml|
      xml.Shipment {
        xml.PAR("USERNAME" => TracerGpsIntegration.user, "PASSWORD" => TracerGpsIntegration.password)
        xml.REQ("NAME" => TracerGpsIntegration.delivery_api_name)
        xml.GPSUnitId gps_device_id
        xml.ShipmentId gps_shipment_id
        xml.VehicleNumber vehicle_number
        xml.VehicleProviderCode vehicle_service_provider_code
        xml.DeliveryDate format_time(delivery_time)
      }
    end
    builder.to_xml
  end

  def gps_shipment_id
    requestable.is_a?(Manifest) ? requestable.number : challan.number
  end

  def gps_device_id
    @gps_device_id ||= challan.gps_identifier
  end

  private 
  def requestable
    @requestable ||= challan.requestable_for_billing.presence || challan.requestable
  end

  def vehicle_number
    challan.vehicle_number
  end

  def vehicle_service_provider_code
    challan.service_provider.try(:code)
  end

  def delivery_time
    challan.delivered_at
  end

  def format_time(t)
    t.try(:strftime, '%Y-%m-%dT%H:%M:%S%:z')
  end
end

