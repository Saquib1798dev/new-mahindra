require 'shipx/shipx_geo_coder'

class TransporterGpsIntegration 
  API_NAME = "Transporter API"
  attr_reader :company, :user

  def initialize(company)
    @company = company
  end

  def record_location(params)
    shipment_params = params.try(:[], "Shipment")
    user = params.try(:[], :user)
    data = GeoLocation.new(company, user, shipment_params)
    Rails.logger.info "BA-Track: Received track location started #{data.mobile_number} #{data.shipment_identifier}"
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
                              reported_by: API_NAME,
                              recorded_by: user&.id
                             )
    Rails.logger.info "BA-Track: Received track location ended #{data.mobile_number} #{data.shipment_identifier} #{data.try(:event_type)} #{data.try(:event_time)}"
  end

end

class TransporterGpsIntegration::GeoLocation
  attr_reader :company, :shipment, :user

  def initialize(company, user, data={})
    raise APIError.new(message: "Invalid Parameters for data processing", status: APIError::RecordInvalid, code: "API00002") unless data.present? && company.present?
    @company = company
    @user = user
    @shipment = data
    validate
  end

  def shipx_customer_id
    company&.shipx_customer&.id
  end

  def mobile_number
    TranstechHelper.normalize_phone(shipment["MobileNumber"], false)
  end

  def shipment_identifier
    shipment["ShipmentId"]
  end

  def shipment_number
    shipment["ShipmentNumber"]
  end

  def gps_identifier
    shipment["GPSUnitID"]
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
    stop["Location_Id"].presence || "" 
  end

  def event_location
    location = stop["Location"].to_s.strip
    return location if location.present?
    if event_location_facility_id.present?
      facility_name = Facility.find_by_id(event_location_facility_id).try(:full_name)
      return facility_name if facility_name.present?
    end
    return "Destination" if event_type == Event::VEHICLE_REACHED
    return "" unless lat.present? && lng.present?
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
    return if shipment_identifier.blank? && shipment_number.blank?
    return @eventable if @eventable.present?
    @eventable = get_lr
  end

  def get_lr
    lr = user.find_deliverable_consignment_by_id(shipment_identifier) if shipment_identifier.present?
    lr = user.find_deliverable_consignment_by_number(shipment_number) if lr.blank? && shipment_identifier.blank? && shipment_number.present?
    lr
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
    errors.push("No coordinate information") unless (lat.present? && lng.present?) || (event_location.present?)
    errors.push("No Record Found") if eventable.blank?
    errors.push("Not yet dispatched") if eventable.present? && !(eventable.dispatched? || eventable.dispatch_date.present?)
    errors.push("Already Delivered") if eventable.present? && eventable.delivered?
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid, code: "API00002") if errors.present?
  end

  def stop
    shipment["Stop"] || {}
  end

end