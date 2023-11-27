class AttachedVehicleImport < BaseImport
  FIELDS = { 'vehicle_id'                     => {title: "Vehicle Number", mandatory: true, modifier: proc{|i,x,v| i.get_vehicle_id(x.try(:upcase))}},
             'truck_category_id'              => {modifier: proc{|i,x,v| i.get_truck_category_id(v['vehicle_id'])}},
             'vendor_id'                      => {title: "Attached From", mandatory: true, modifier: proc{|i,x,v| i.get_provider_or_receiver(x, "vendor")}},
             'vendor_contract_name'           => {modifier: proc{|i,x,v| i.sanitize_xlsx_str(x) if x.present?}},
             'vendor_contract_id'             => {modifier: proc{|i,x,v| i.get_contract_id(v['vendor_id'], v['vendor_contract_name'], "vendor")}},
             'attachment_starts_at'           => {title: "Attachment Start Date", type: :date},
             'attachment_ends_at'             => {title: "Attachment End Date", type: :date},
             'facility_id'                    => {title: "Attachment Facility", mandatory: true, modifier: proc{|i,x,v| i.get_facility_id(x)}},
             'driver_number'                  => {modifier: proc{|i,x,v| i.normalize_phone(x)}},
             'driver_name'                    => {},
             'license_number'                 => {},
             'licence_expiring_date'          => {type: :date},
             'driver_id'                      => {modifier: proc{|i,x,v| i.get_driver_id(v)}},
             'target_distance'                => {type: :float},
             'customer_id'                    => {title: "Provided To", modifier: proc{|i,x,v| i.get_provider_or_receiver(x, "customer")}},
             'customer_contract_name'         => {modifier: proc{|i,x,v| i.sanitize_xlsx_str(x) if x.present?}},
             'customer_contract_id'           => {modifier: proc{|i,x,v| i.get_contract_id(v['customer_id'], v['customer_contract_name'], "customer")}},
             'provided_starts_at'             => {title: "Provided Start Date", type: :date},
             'provided_ends_at'               => {title: "Provided End Date", type: :date},
             'trip_type'                      => {title: "TripType", modifier: proc{|i,x,v| i.assign_truck_type(x)}}
           }

  CONFIG = { model: AttachedVehicle,
             type: :master,
             custom_update_action:  :attached_vehicle_action
           }

  def attached_vehicle_action(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields)
    validate(attrs)
    attached_vehicle = get_attached_vehicle(attrs)
    if attached_vehicle.present?
      update_attached_and_provided_vehicle!(attrs, attached_vehicle)
    else
      create_attached_and_provided_vehicle!(attrs)
    end
  end

  def validate(attrs)
    errors = []
    if attrs['attachment_starts_at'].present? && attrs['attachment_ends_at'].present?
      if attrs['attachment_starts_at'] > attrs['attachment_ends_at']
        errors << "Invalid end date"
      end
    end
    if attrs['vendor_contract_name'].present? && attrs['vendor_contract_id'].blank?
      errors << "#{attrs['vendor_contract_name']} not valid/found"
    end
    if attrs['customer_contract_id'].present? && attrs['customer_contract_name'].present? && attrs['customer_contract_id'].blank?
      errors << "#{attrs['customer_contract_name']} not valid/found"
    end
    if attrs['driver_number'].present? && attrs['driver_id'].blank?
      errors << "#{attrs['driver_number']} not valid/found"
    end

    unless is_trip_type_valid?(attrs['trip_type'])
      errors << "#{attrs['trip_type']} is Invalid"
    end

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.present?
  end

  def is_trip_type_valid?(trip_type)
    return true unless trip_type.present?
    creator_company.get_trip_types.detect{|tt| tt.downcase == trip_type.downcase}.present?
  end


  def get_attached_vehicle(values)
    attached_vehicle = @file_uploader.creator.leased_vehicles.where(service_receiver_id: creator_company.id, vehicle_id: values['vehicle_id']).
                        where("starts_at = ? AND ends_at = ?", values['attachment_starts_at'].try(:midnight), values['attachment_ends_at'].try(:end_of_day)).first
  end

  def get_vehicle_id(vehicle_number)
    if vehicle_number.present?
      vehicle = Vehicle.find_by_registration_number(vehicle_number)
      vehicle_id = vehicle.try(:id)
    end
  end

  def get_truck_category_id(vehicle_id)
    if vehicle_id.present?
      vehicle = Vehicle.find_by_id(vehicle_id)
      truck_category_id = vehicle.try(:truck_category_id)
    end
  end

  def get_provider_or_receiver(provider_receiver, type = nil) # #search based on name/code
    if provider_receiver.present?
      if type == "vendor"
        company = creator_company.vendors.find_by_name(provider_receiver) ||
                  creator_company.vendors.find_by_code(provider_receiver)
        company = nil if company == creator_company
      else
        company = creator_company.customers.find_by_name(provider_receiver) || 
                  creator_company.customers.find_by_code(provider_receiver)
        company = nil if company == creator_company
      end
      company.try(:id)
    end
  end

  def get_contract_id(company_id, contract_name, type = nil)
    contract_id = nil
    if contract_name.present? && company_id.present?
      if type == 'vendor'
        contracts = creator_company.vendor_contracts.where(vendor_id: company_id)
      else
        contracts = creator_company.customer_contracts.where(customer_id: company_id)
      end
      contracts = contracts.where(name: contract_name, defined_by: Contract::DEFINED_BY_ATTACHED_VEHICLE).all
      if contracts.present? && contracts.size == 1
        contract_id  = contracts.first.try(:id)
      end
    end
    contract_id
  end

  def get_facility_id(facility_name) #search facility based on name/code
    facility = nil
    if facility_name.present?
      facility = creator_company.facilities.find_by_name(facility_name)||
                 creator_company.facilities.find_by_code(facility_name)
    end
    facility.try(:id)
  end

  def get_driver_id(values)
    number = normalize_phone(values['driver_number'])
    return nil if number.blank?

    subscribed_driver = creator_company.subscribed_drivers.eager_load(:driver).where('drivers.mobile_number = ?', number).last

    if subscribed_driver.blank?
      driver = Driver.get_driver(number)
      driver = Driver.create(name: values['driver_name'],
                             mobile_number: number,
                             license: values['license_number'],
                             licence_expiring_at: values['licence_expiring_date']) if driver.blank? && values['driver_name'].present?
      if driver.present?
        subscribed_driver = creator_company.subscribed_drivers.find_by_driver_id(driver.id) || 
                 creator_company.subscribed_drivers.create(driver_id: driver.id)
      end
    end
    subscribed_driver.try(:driver_id)
  end

  #update attached_vehicle from file import
  def update_attached_and_provided_vehicle!(values, attached_vehicle)
    AttachedVehicle.transaction do
      attached_vehicle.driver_id       = values['driver_id'] if values['driver_id'].present?
      attached_vehicle.target_distance = values['target_distance'] if values['target_distance'].present?
      attached_vehicle.starts_at       = values['attachment_starts_at'] if values['attachment_starts_at'].present?
      attached_vehicle.ends_at         = values['attachment_ends_at'] if values['attachment_ends_at'].present?
      attached_vehicle.trip_type       = values['trip_type'] if values['trip_type'].present?
      if attached_vehicle.attached_vehicle_orders.blank?
        attached_vehicle.vehicle_id           = values['vehicle_id'] if values['vehicle_id'].present?
        attached_vehicle.truck_category_id    = values['truck_category_id'] if values['truck_category_id'].present?
        attached_vehicle.service_provider_id  = values['vendor_id'] if values['vendor_id'].present?
        attached_vehicle.facility_id          = values['facility_id'] if values['facility_id'].present?
        attached_vehicle.contract_id          = values['vendor_contract_id'] if values['vendor_contract_id'].present?
      end
      attached_vehicle.save! if attached_vehicle.changed?
      if values['customer_id'].present?
        start_date = values['provided_starts_at'] || values['attachment_starts_at']
        end_date   = values['provided_ends_at'] || values['attachment_ends_at']
        provided_vehicle = @file_uploader.creator.provided_vehicles.where(service_provider_id: creator_company.id, vehicle_id: values['vehicle_id']).
                            where("starts_at <= :e AND :s <= ends_at", {s: start_date.try(:midnight), e: end_date.try(:end_of_day)}).first
        if provided_vehicle.present?
          update_provided_vehicle!(values, provided_vehicle, attached_vehicle)
        else
          create_provided_vehicles!(values, attached_vehicle)
        end
      end
    end
  end

  def update_provided_vehicle!(values, provided_vehicle, av)
    start_date = values['provided_starts_at'] || values['attachment_starts_at']
    end_date   = values['provided_ends_at'] || values['attachment_ends_at']

    validate_provided_vehicle_date_range(start_date, end_date, av) if start_date.present? && end_date.present?

    provided_vehicle.driver_id   = values['driver_id'] if values['driver_id'].present?
    provided_vehicle.target_distance = values['target_distance'] if values['target_distance'].present?
    provided_vehicle.starts_at   = start_date if start_date.present?
    provided_vehicle.ends_at     = end_date if end_date.present?
    provided_vehicle.trip_type   = values['trip_type'] if values['trip_type'].present?
    if provided_vehicle.attached_vehicle_orders.blank?
      provided_vehicle.vehicle_id             = values['vehicle_id'] if values['vehicle_id'].present?
      provided_vehicle.truck_category_id      = values['truck_category_id'] if values['truck_category_id'].present?
      provided_vehicle.service_receiver_id    = values['customer_id']
      provided_vehicle.facility_id            = values['facility_id'] if values['facility_id'].present?
      provided_vehicle.contract_id            = values['customer_contract_id'] if values['customer_contract_id'].present?
    end
    provided_vehicle.save! if provided_vehicle.changed?
  end

  #build provided_vehicle
  def create_provided_vehicles!(values, attached_vehicle)
    start_date = values['provided_starts_at'] || values['attachment_starts_at']
    end_date   = values['provided_ends_at'] || values['attachment_ends_at']

    validate_provided_vehicle_date_range(start_date, end_date, attached_vehicle) if start_date.present? && end_date.present?
    attached_vehicle.provided_vehicles.create!(
                                service_receiver_id: values['customer_id'],
                                vehicle_id: values['vehicle_id'],
                                service_provider_id: creator_company_id,
                                truck_category_id: values['truck_category_id'],
                                target_distance: values['target_distance'],
                                facility_id: values['facility_id'],
                                driver_id: values['driver_id'],
                                starts_at: values['provided_starts_at'] || values['attachment_starts_at'],
                                ends_at: values['provided_ends_at'] || values['attachment_ends_at'],
                                contract_id: values['customer_contract_id'],
                                trip_type: values['trip_type'],
                                target_distance_uom: 'Month'
                                )
  end

  def validate_provided_vehicle_date_range(start_date, end_date, attached_vehicle)
    unless start_date.between?(attached_vehicle.starts_at.midnight.to_datetime, attached_vehicle.ends_at.end_of_day.to_datetime) ||
           end_date.between?(attached_vehicle.starts_at.midnight.to_datetime, attached_vehicle.ends_at.end_of_day.to_datetime)
      raise APIError.new(message: "Provided vehicles not within leased vehicle validity range", status: APIError::RecordInvalid)
    end
    if attached_vehicle.provided_vehicles.present?
      if attached_vehicle.provided_vehicles.where("starts_at <= :e AND :s <= ends_at", {s: start_date.midnight, e: start_date.end_of_day}).count > 0
        raise APIError.new(message: "Provided vehicles vehicle has already been attached", status: APIError::RecordInvalid)
      end
    end
  end

  #create attached vehicle
  def create_attached_and_provided_vehicle!(data)
    AttachedVehicle.transaction do
      attached_vehicle = AttachedVehicle.create!(
                            vehicle_id: data['vehicle_id'],
                            service_provider_id: data['vendor_id'],
                            service_receiver_id: creator_company_id,
                            truck_category_id: data['truck_category_id'],
                            facility_id: data['facility_id'],
                            driver_id: data['driver_id'],
                            starts_at: data['attachment_starts_at'],
                            ends_at: data['attachment_ends_at'],
                            target_distance: data['target_distance'],
                            contract_id: data['vendor_contract_id'],
                            trip_type: data['trip_type'],
                            target_distance_uom: 'Month')
      create_provided_vehicles!(data, attached_vehicle) if data['customer_id'].present?
    end
  end

  def assign_truck_type(_type)
    return nil unless _type.present?
    tt = creator_company.get_trip_types.detect{|tt| tt.downcase == _type.downcase}.presence || _type
  end

end
