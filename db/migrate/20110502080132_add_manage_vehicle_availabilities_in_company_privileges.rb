class AddManageVehicleAvailabilitiesInCompanyPrivileges < ActiveRecord::Migration
  def self.up
    CompanyPrivilege.create!(:description => 'Manage Vehicle Availabilities', :name => 'manage_vehicle_availabilities')
  end

  def self.down
    c = CompanyPrivilege.find_by_name('manage_vehicle_availabilities')
    c.destroy if c.present?
  end
end
