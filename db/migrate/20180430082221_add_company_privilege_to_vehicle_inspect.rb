class AddCompanyPrivilegeToVehicleInspect < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'inspect_vehicle_on_handheld', description: 'Inspect Vehicles', privilege_classification: 'Vehicles') unless CompanyPrivilege.find_by_name('inspect_vehicle_on_handheld').present?
  end

  def down
    CompanyPrivilege.where(name: 'inspect_vehicle_on_handheld').map(&:destroy)
  end
end
