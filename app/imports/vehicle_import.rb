class VehicleImport < BaseImport
  FIELDS = {
    'registration_number'  => { title: 'VehicleNumber', mandatory: true, modifier: proc{|i, x, v| Vehicle.sanitize(x)} },
    'truck_category_id'    => { title: 'VehicleCategory', mandatory: true, modifier: proc{|i, x, v| i.get_vehicle_category(x)} },
    'owners_name'          => { title: 'OwnersName' },
    'permit_number'        => { title: 'PermitNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'chasis_number'        => { title: 'ChasisNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'engine_number'        => { title: 'EngineNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'insurance_number'     => { title: 'InsuranceNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'insurance_with'       => { title: 'InsuranceWith' },
    'manufacturer_name'    => { title: 'ManufacturerName' },
    'manufacturer_model'   => { title: 'ManufacturerModel' },
    'np_available'         => { title: 'NpAvailable' },
    'permit_expiring_at'   => { title: 'PermitExpiringAt', type: :string},
    'fc_status'            => { title: 'FcStatus' },
    'pollution_control_number' => { title: 'PollutionControlNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'pollution_control_expiring_at' => { title: 'PollutionControlExpiringAt', type: :string },
    'fastag_number'        => { title: 'FastagNumber', modifier: proc{|i, x, v| TranstechHelper.sanitize_xlsx_str(x)} },
    'is_blacklisted'       => { title: 'BlackListed' },
    'notes'                => { title: 'Notes' },
    'create_or_modify'     => { modifier: proc{|i,x,v| true} },
    'company_id'           => { modifier: proc{|i,x,v| i.creator_company_id} },
    'creator_id'           => { modifier: proc{|i,x,v| i.file_upload_user_id} },
    'gps_device_id'        => { title: 'Gps', modifier: proc{|i,x,v| i.get_gps_id(i,x,v)} },
  }

  CONFIG = {
    model: Vehicle, 
    type: :master, 
    dbaction: :create,
    save_method: :create_with_subscription!,
    row_modifiers: [proc {|i, v| i.assign_pollution_date(v)}]
           }

  def get_vehicle_category(name)
    tc = TruckCategory.select{|a| a.name.match(Regexp.new(Regexp.escape(TranstechHelper.sanitize_xlsx_str(name).to_s), true))}
    tc = TruckCategory.where(name: TranstechHelper.sanitize_xlsx_str(name).to_s) if tc.count != 1
    tc.size == 1 ? tc.first.id : nil
  end

  def assign_pollution_date(values)
    if values["pollution_control_expiring_at"].present? && values["pollution_control_expiring_at"].is_date? 
       values["pollution_control_expiring_at"] = values["pollution_control_expiring_at"]
    else
      values["pollution_control_expiring_at"] = nil
    end
  end

  def get_gps_id(i,x,v)
    gps = GpsDevice.where(identifier: x).first
    gps.present? ? gps.try(:id) : nil
  end  

end
