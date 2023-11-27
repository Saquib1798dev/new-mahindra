class ShipxGpsIntegration
  ORIGIN_STOP = "P"
  DESTINATION_STOP = "D"
  WAYPOINT_STOP = "W"
  INTRANSIT_STOP = "H"

  attr_reader :company, :user
    
  class << self
    def skip_dispatch_update?
      true
    end

    def skip_delivery_update?
      true
    end
  end

  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "trip")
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
                              phone_number: data.driver_mobile,
                              recorded_by: data.driver_name + ', ' + data.driver_mobile,
                              reported_by: data.reported_by,
                              eventable_id: data.get_eventable_id,
                              eventable_type: data.get_eventable_type
                             )

    data.mark_tracking_started_if_required!
  end

  def send_dispatch_event(challan)
    # dummy
  end

  def send_delivery_event(challan)
    #dummy
  end

end

class ShipxGpsIntegration::GeoLocation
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
    shipment["number"]
  end

  def logged_at
    event_time.present? && Time.zone.parse(event_time) || Time.zone.now
  end

  def lat
    stop.try(:[], "latitude")
  end

  def lng
    stop.try(:[], "longitude")
  end

  def event_type
    case
    when enroute_update? then Event::IN_TRANSIT
    when way_point? then Event::IN_TRANSIT
    when vehicle_left? then Event::VEHICLE_LEFT
    when vehicle_reached? then Event::VEHICLE_REACHED
    else Event::IN_TRANSIT
    end
  end

  def event_location_facility_code
    stop_location_id unless enroute_update?
  end

  def event_location
    stop_location_id
  end

  def gps_identifier
    shipment["gps_unit_id"]
  end

  def vehicle_number
    challan.try(:vehicle_number)
  end

  def vehicle_service_provider_code
    challan.try(:service_provider).try(:code)
  end

  def mark_tracking_started_if_required!
    return unless challan.present?
    challan.mark_tracking_started! unless challan.tracking_started?
  end

  def driver_mobile
    challan.try(:driver1_mobile_number)
  end

  def driver_name
    challan.try(:driver1).try(:name)
  end

  def get_eventable_id
    requestable = challan.requestable
    case requestable
    when Manifest
      requestable.id
    else
      challan.id
    end
  end

  def get_eventable_type
    requestable = challan.requestable
    case requestable
    when Manifest
      'Manifest'
    else
      'Challan'
    end
  end

  def reported_by
    shipment.try(:[], "reported_by").presence || 
      reported_by_from_challan.presence || 
      'Mobile App Tracking' + '(' + driver_name + ', ' + driver_mobile + ')'
  end

  def reported_by_from_challan
    return unless challan.respond_to?(:gps_device) && challan.gps_device.present?
    challan.gps_device&.sim_based? ? "SIM Based Tracker" : "GPS Tracker"
  end

  private

  def challan
    return nil unless challan_id.present?
    @challan ||= Challan.find_by_id(challan_id)
  end

  def challan_id
    shipment.try(:[], "id")
  end

  def validate
    errors = []
    ## Commenting out the gps_device_id validation
    # errors.push("Unknown GPS device") unless gps_device_id.present?
    errors.push("No stop informatioon") unless stop.present?

    if challan.blank?
      errors.push("No trip found")
    elsif vehicle_number.blank?
      errors.push("No vehicle number information")
    end

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def event_time
    shipment.try(:[], "event_time")
  end

  def event_code
    shipment.try(:[], "event")
  end

  def enroute_update?
    event_code == 'En-Route'
  end
  
  def vehicle_left?
    event_code == 'Vehicle Left'
  end

  def vehicle_reached?
    event_code == 'Vehicle Reached'
  end

  def stop
    @stop ||= shipment.try(:[], "stop")
  end

  def stop_type
    stop.try(:[], "stop_type").to_s.strip
  end

  def way_point?
    stop_type.present? && stop_type == ShipxGpsIntegration::WAYPOINT_STOP
  end

  def stop_location_id
    stop.try(:[], "location")
  end
end
