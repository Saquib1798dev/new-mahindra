class ChallanImport < BaseImport
  FIELDS = { 'reference_number'          => {title: 'Number', mandatory: true},
             'reference_type'            => {title: 'Type', mandatory: true, modifier: proc{|i, x, v| i.get_type(x)}},
             'number'                    => {title: 'VHC/LR#'},
             'service_provider_id'       => {title: 'Transporter',mandatory: true, modifier: proc{|i,x,v| i.get_vendor_id(x, x)}},
             'creator_id'                => { modifier: proc{|i,x,v| i.file_upload_user_id}},
             'attr_vehicle_number'       => {title: 'VehicleNumber'},
             'vehicle_id'                => {modifier: proc{|i, x, v| i.get_vehicle_id(v)}},
             'attr_vehicle_type'         => {title: 'VehicleType'},
             'truck_category_id'         => { modifier: proc{|i, x, v| i.get_vehicle_category(v)}},
             'driver_name'               => {title: 'DriverName'},
             'driver_mobile_number'      => {title: 'DriverMobileNumber'},
             'driver1_id'                => { modifier: proc{|i, x, v| i.get_driver_id(v)}},
             'dispatch_date_and_time'    => {title: 'DispatchedDateAndTime', type: :datetime},
             'attr_engine_number'        => {title: 'EngineNumber'},
             'attr_chasis_number'        => {title: 'ChasisNumber'},
             'attr_permit_number'        => {title: 'PermitNumber'},
             'attr_insurance_number'     => {title: 'InsuranceNumber'},
             'attr_insurance_with'       => {title: 'InsuranceWith'},
             'attr_gps_device_name'      => {title: 'GpsDeviceName'},
             'attr_gps_device_id'        => {modifier: proc{|i, x, v| i.get_gps_device_id(v)}},
             'is_market_vehicle'           => {title: 'Spotvehicle', type: :boolean},
             'driver2_name'              => {title: 'Driver2'},
             'driver2_mobile_number'     => {title: 'Driver2MobileNumber'}, 
             'driver2_id'                => {modifier: proc{|i, x, v| i.get_driver2_id(v)}},
             'attr_seal_number'          => {title: 'SealNumber'},
             'attr_seal_number2'         => {title: "SealNumber2"}
           }

  CONFIG = { model:         Challan,
             type:          :transaction,
             custom_update_action: :create_challan_through_import
           }

  def get_type(attrs)
    case attrs.to_s.classify.downcase
    when "lr", "consignment" then "lr"
    when "manifest", "trip" then  "manifest"
    when "request", "pickup request" , 'quote' then "request"
    else "invalid"
    end
  end

  def get_vendor_id(id_or_code, name)
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, false)
  end

  def get_vehicle_id(values)
    vehicle_number = values['attr_vehicle_number']
    return unless vehicle_number.present?
    vehicle = Vehicle.find_by_registration_number(vehicle_number)
    vehicle_id = vehicle.try(:id)
  end

  def get_vehicle_category(values)
    name = values['attr_vehicle_type']
    return nil unless name.present?
    tc = TruckCategory.select{|a| a.name.match(Regexp.new(Regexp.escape(sanitize_xlsx_str(name).to_s), true))}
    tc = tc.select{|tr| tr.name.to_s.downcase == name.downcase } if tc.size > 1
    tc.size == 1 ? tc.first.id : nil
  end

  def get_driver_id(values)
    return nil if values['driver_mobile_number'].blank? 
    mobile_number, driver_name = normalize_phone(values['driver_mobile_number']), values['driver_name']
    d = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
    d = Driver.create(name: driver_name, mobile_number: mobile_number) if d.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
    d.try(:id)
  end

  def get_gps_device_id(values)
    return nil unless values['attr_gps_device_name'].present?
    gps_devices = GpsDevice.where(identifier: values['attr_gps_device_name']).preload(:service_provider).all
    gps_devices.last.try(:id)
  end

  def get_driver2_id(values)
    return nil if values['driver2_mobile_number'].blank? 
    mobile_number, driver_name = normalize_phone(values['driver2_mobile_number']), values['driver2_name']
    d = Driver.where("company_id is null AND mobile_number = ?", mobile_number).last
    d = Driver.create(name: driver_name, mobile_number: mobile_number) if d.blank? && TranstechHelper.valid_mobile_number?(mobile_number) && driver_name.present?
    d.try(:id)
  end

  def get_requestable(number, type, sp_id)
    return if (number.blank? && type == "invalid")
    if type == "lr"
      lr = TransportOrder.where(number: number, service_provider_id: sp_id).uncanceled.all
      lr = TransportOrder.where(invoice_number: "Lr# " + number, service_provider_id: sp_id).uncanceled.all unless lr.size == 1
      requestable = lr.size == 1 ? lr.first.try(:master_lr) : nil
    end
    requestable = Manifest.where(number: number, service_provider_id: sp_id).first if type == "manifest"
    _number = number.gsub!(/[^0-9]/, '')
    requestable = Quote.where(id: _number).joins(:quote_service_provider_responses).where('responses.service_provider_id = ?', sp_id).where('requests.status <> ?', Request::CANCELED).all.first if type == "request"
    requestable
  end

  def check_validation_for_create_vhc(attrs)
    errors = []
    errors << 'Invalid Driver Details' if attrs['driver1_id'].blank? || attrs['driver_name'].blank? || attrs['driver_mobile_number'].blank?
    errors << 'Vehicle Number field is missing' if attrs['attr_vehicle_number'].blank?
    errors << 'Invalid Vehicle Type' if attrs['truck_category_id'].blank? && attrs['attr_vehicle_type'].present?
    errors << 'Invalid Driver2 Details' if attrs['driver2_id'].blank? && (attrs['driver2_name'].present? || attrs['driver2_mobile_number'].present?)
    errors << 'Invalid GPS Device Name' if attrs['attr_gps_device_id'].blank? && attrs['attr_gps_device_name'].present?
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

  def check_validation_for_create_lr(sp,attrs)
    errors = []
    errors << 'Invalid Vehicle Type' if attrs['attr_vehicle_type'].present?
    errors << 'Invalid GPS Device Name' if attrs['attr_gps_device_name'].present?
    errors << 'Invalid Driver Details' if (attrs['driver_name'].present? || attrs['driver_mobile_number'].present?)
    errors << 'Invalid Driver2 Details' if (attrs['driver2_name'].present? || attrs['driver2_mobile_number'].present?)
    errors << 'Invalid Vehicle Details' if (attrs['attr_engine_number'].present? || attrs['attr_chasis_number'].present? || attrs['attr_permit_number'].present? || 
                                            attrs['attr_insurance_number'].present? || attrs['attr_insurance_with'].present? || attrs['is_market_vehicle'].present? )
    errors << 'LR should be provided' if (attrs['number'].blank? && !sp.auto_generate_lr_number?)
    errors << 'Invalid VHC/LR#' if (attrs['number'].present? && sp.auto_generate_lr_number?)
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

  def get_values(requestable, procurement_request,response, sp, attrs, is_for_lr = false)
    vehicle = Vehicle.find_by_id(attrs['vehicle_id']) if attrs['vehicle_id'].present?
    values = Hash.new
    values['number']                = attrs['number'].presence
    values['request_id']            = procurement_request.try(:id)
    values['service_provider_id']   = attrs['service_provider_id'].presence
    if is_for_lr
      values['should_generate_lr_number'] = true if sp.auto_generate_lr_number?
      values['vehicle_number']            = attrs['attr_vehicle_number'].presence || vehicle.try(:registration_number)
    else
      values['attr_vehicle_number']   = attrs['attr_vehicle_number'].presence || vehicle.try(:registration_number)
      values['truck_category_id']     = attrs['truck_category_id'].presence || requestable.try(:truck_category_id)
      values['driver1_id']            = attrs['driver1_id'].presence
      values['fleet_owner']           = response.service_provider.try(:name)
      values['fleet_owner_contact']   = response.try(:serving_facility).try(:contact_details, '/ ')
      values['attr_engine_number']    = attrs['attr_engine_number'].presence || vehicle.try(:engine_number)
      values['attr_chasis_number']    = attrs['attr_chasis_number'].presence || vehicle.try(:chasis_number)
      values['attr_permit_number']    = attrs['attr_permit_number'].presence || vehicle.try(:permit_number)
      values['attr_insurance_number'] = attrs['attr_insurance_number'].presence ||  vehicle.try(:insurance_number)
      values['attr_insurance_with']   = attrs['attr_insurance_with'].presence  ||  vehicle.try(:insurance_with)
      values['driver2_id']            = attrs['driver2_id'].presence
      values['attr_gps_device_id']    = attrs['attr_gps_device_id'].presence
      values['transport_order_extension_attributes'] = { 'is_market_vehicle' => "true" } if attrs['is_market_vehicle'].present?
    end
    values
  end

  def get_seal_number_count(requestable, service_provider, attrs)
    tc_id = attrs['truck_category_id'].presence || requestable.try(:truck_category_id).presence
    serviced_tc = service_provider.serviced_truck_categories.find_by_truck_category_id(tc_id) if service_provider.present? && tc_id.present?
    serviced_tc.try(:seal_number_count).to_i if serviced_tc.present?
  end

  def create_challan_through_import(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields).with_indifferent_access
    dispatch_date = attrs['dispatch_date_and_time']
    errors = []
    user = User.find_by_id(attrs['creator_id'])
    service_provider = ServiceProvider.find_by_id(attrs['service_provider_id'])
    requestable = get_requestable(attrs['reference_number'], attrs['reference_type'], creator_company_id)

    errors << "Invalid Transporter" if service_provider.nil?
    errors << "Invalid Type" if attrs['reference_type'] == "invalid"
    errors << "Invalid Reference Number" if requestable.nil?
    errors << "Could not create challan" if requestable.is_a?(Lr) && (requestable.canceled? || requestable.lost? || requestable.unclaimed?)
    errors << "Request can't be dispatched" if requestable.is_a?(Quote) && dispatch_date.present?
    errors << "Invalid Seal Number(s)" if dispatch_date.blank? && (attrs['attr_seal_number'].present? || attrs['attr_seal_number2'].present?)
    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
    check = (requestable.is_a?(Manifest) && requestable.can_procure? && !requestable.procurement_request_booked? && !requestable.spot_authorization_required?) ||
            (requestable.is_a?(Lr) && requestable.show_procure?(user) && requestable.still_to_be_procured?) ||
            (requestable.is_a?(Quote) && requestable.is_full_load && !requestable.procurement_req_is_booked? && requestable.number_of_trucks_required == 1 && !requestable.spot_authorization_required?)
    raise APIError.new(message: "Challan can't be procured or Challan is already created", status: APIError::RecordInvalid) unless (check && !requestable.challan.present?)
    if requestable.is_a?(Manifest) || requestable.is_a?(Lr)
      procurement_request = requestable.procurement_request
    elsif requestable.is_a?(Quote)
      procurement_request = requestable.procurement_requests.compact.uniq.first
    end

    Challan.transaction do
      if procurement_request.blank?
        procurement_request = requestable.build_new_procurement_request
        procurement_request.can_request_create_responses, procurement_request.current_user, procurement_request.status = false, user, Quote::PROCESSED
        procurement_request.save!
      end
      response = procurement_request.booked_response
      response = procurement_request.book_response_now(service_provider) if response.nil?
      if procurement_request.is_full_load?
        check_validation_for_create_vhc(attrs)
        values = get_values(requestable, procurement_request, response, service_provider, attrs)
      else
        check_validation_for_create_lr(service_provider,attrs)
        values = get_values(requestable, procurement_request, response, service_provider, attrs, true)
      end
      document = creator_company.build_document_from_procurement_response(response)
      document.build_transport_order_extension
      document.assign_attributes(values)
      document.all_documents_for_quote_created = procurement_request.requestable.last_document_for_request? if procurement_request.try(:requestable).is_a?(Quote)
      document.create_and_propagate!
      document.save!
    
      if dispatch_date.present? && (requestable.is_a?(Manifest) || requestable.is_a?(Lr))
        seal_numbers = {}
        seal_number_count = get_seal_number_count(requestable, service_provider, attrs)
        if (attrs['attr_seal_number'].present? || attrs['attr_seal_number2'].present?)
          raise APIError.new(message: "Invalid Seal Number", status: APIError::RecordInvalid) if seal_number_count == 0
          seal_numbers[:seal_number], seal_numbers[:seal_number2] = attrs['attr_seal_number'].presence, attrs['attr_seal_number2'].presence
        end
        dispatch = document.dispatch_requestable(service_provider, nil, dispatch_date.to_datetime, true, seal_numbers)
        raise APIError.new(message: "Challan can't be created & dispatched", status: APIError::RecordInvalid) unless dispatch
      end
    end
  end

  private
end

