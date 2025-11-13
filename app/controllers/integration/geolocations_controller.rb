class Integration::GeolocationsController < Integration::IntegrationsController 
  before_action :authenticate_api_user
  #ssl_required  :track

  def track
    Rails.logger.error("inside track")
    tracking_impl_klass = params[:track_type] == "lr" ? ptl_tracking_impl_klass : gps_impl_klass
    Rails.logger.error("tracking_impl_klass #{tracking_impl_klass}")
    raise APIError.new(message: "Unknown source", status: APIError::RecordInvalid, code: "API00021") unless tracking_impl_klass.present?
    params[:user] = current_user
    is_invalid = check_validations(params)

    if is_invalid.present?
      respond_to do |format|
        format.xml  { render xml: error_message(is_invalid).to_xml(root: :error) }
        format.json { render json: { error: error_message(is_invalid) }.as_json }
        format.any  { render json: { error: error_message(is_invalid) }.as_json }
      end
    else
      Rails.logger.error("inside else current_company #{current_company&.id} params #{params.inspect}")
      tracking_impl_klass.new(current_company).record_location(params)

      respond_to do |format|
        if tracking_impl_klass.to_s == "InfotrackGpsIntegration"
          format.json { render json: { success: success_message }.as_json }
        else
  	      format.json { render json: { success: success_message }.as_json }
          format.xml  { render xml: success_message.to_xml(root: :success) }
  	      format.any  { render json: { success: success_message }.as_json }
        end
      end
    end
  end

  private 

  def success_message
    { message: "succesfully recorded geolocation" }
  end

  def error_message(message)
    { message: message }
  end

  def gps_impl_klass
    @gps_impl_klass ||= current_company.try(:gps_integration_impl)
  end

  def ptl_tracking_impl_klass
    @ptl_tracking_impl_klass ||= current_company.try(:ptl_tracking_integration_impl)
  end

  def current_company
    current_user.try(:employed_by)
  end

  def check_validations(params)
    errors = []
    trip_no = params["TransmissionDetails"]["Shipment"]["Shipment_Id"]
    location_id = params["TransmissionDetails"]["Shipment"]["Stops"]["Stop"]["Location_Id"]
    event_code = params["TransmissionDetails"]["Shipment"]["Events"]["Event"]["EventCode"]
    equipment_id = params["TransmissionDetails"]["Shipment"]["Equipment"]["Equipment_Id"]
    gps_unit_id = params["TransmissionDetails"]["Shipment"]["GPSDetails"]["GPSUnitID"]
    gps_vendor = params["TransmissionDetails"]["Shipment"]["GPSDetails"]["GPSVendor"]
    event_time = params["TransmissionDetails"]["Shipment"]["Events"]["Event"]["EventDateTime"]

    if event_time.present?
      begin
        Time.zone.parse(event_time)
      rescue ArgumentError => e
        Rails.logger.error("Invalid event_time format: #{event_time} — #{e.message}")
        errors << "Invalid event time format: #{event_time}"
      end
    else
      errors << "Event date time is blank"
    end

    if trip_no.present?
      manifest = Manifest.find_by_number(trip_no)

      if manifest.present?
         # validate location id
        errors << check_location_id_from_trip(manifest, location_id)

        # validate equipment id
        errors << check_equipment_id(manifest, equipment_id)

        # validate GPS unit id
        errors << check_gps_unit_id(manifest, gps_unit_id)

        # validate GPS vendor
        errors << check_gps_vendor(manifest, gps_vendor)

        # validate BA assigned or not
        errors << check_ba_assigned?(manifest)

        # validate vehicle assigned or not
        errors << check_vehicle_Assigned?(manifest)

        # validate if ready for pickupdate is greator or not with vehicle left event
        errors << check_pickup_date_from_trip(manifest, event_time)

        errors << "Future Events cannot be recorded" if Time.zone.parse(event_time).to_date > Time.now.to_date

        # validate lrs on trip
        if manifest.invalid_lr_present?
          manifest&.lrs&.each do |lr|
            Rails.logger.error("validate lrs on trip  #{lr.inspect}")
            next if lr&.consignor_address_id != location_id&.to_i

            errors << check_validate_lrs(lr)
          end
        end

        # validate vehicle is already in active for another trip
        errors << check_already_active_vehicle(manifest)
      else
        errors << "Shipment id not found"
      end
    else
      errors << "Shipment id is blank"
    end
    errors.compact.join(", ")
    # validate event code
    # check_event_code(event_code)
  end

  def check_gps_vendor(manifest, gps_vendor)
    "Entered wrong GpsVendor" unless gps_vendor == manifest&.challan&.gps_device&.service_provider&.code
  end

  def check_gps_unit_id(manifest, gps_unit_id)
    if gps_unit_id.present?
      "GPSUnitID doesn't matched with trip's challan" unless manifest&.challan&.gps_device&.identifier == gps_unit_id
    else
      "GPSUnitID is blank"
    end
  end

  def check_equipment_id(manifest, equipment_id)
    if equipment_id.present?
      "Equipment id doesn't matched with trip" unless manifest&.vehicle_number == equipment_id
    else
      "Equipment id is blank"
    end
  end

  def check_location_id_from_trip(manifest, location_id)
    if location_id.present?
      location_id = location_id.to_i
      lr = manifest&.lrs&.select{|lr| lr&.consignor_address_id == location_id || lr&.consignee_address_id == location_id }
      "Location id doesn't matched with trip LR's" unless lr.present?
    else
      "Location id is blank"
    end
  end

  def check_pickup_date_from_trip(manifest, event_time)
      lrs = manifest&.lrs&.select{|lr| Time.zone.parse(event_time).to_date < (lr.lr_date.presence || lr.created_at).to_date }
      "Vehicle left cannot be done before LR creation date, Please check these lrs: #{lrs.pluck(:number).join(',')}" if lrs.present?
  end

  def check_ba_assigned?(manifest)
    "BA not assigned" unless manifest.procurement_request.present? && manifest&.procurement_request&.booked_response.present?
  end

  def check_vehicle_Assigned?(manifest)
    "Vehicle not assigned" unless manifest&.challan.present? && manifest&.challan&.vehicle_id.present?
  end

  def check_validate_lrs(lr)
    Rails.logger.error("inside check validate lr #{lr&.inspect}")
    errors = lr&.first_step_common_errors
    Rails.logger.error("inside errors  #{errors.inspect}")
    "Lr #{lr&.number} having errors: #{errors&.uniq&.join(", ")}" if errors.present?
  end

  def check_already_active_vehicle(manifest)
    challan = manifest&.challan

    if challan.present? && challan.is_a?(Challan)
      active_challans = challan&.active_challans_for_vehicle unless manifest&.outsourced_delivery?

      if active_challans.present?
        requestable_numbers = active_challans&.map(&:procured_for)&.compact&.uniq.join(", ")
        "Already trip(s) active for vehicle: #{requestable_numbers}"
      end
    end
  end
end
