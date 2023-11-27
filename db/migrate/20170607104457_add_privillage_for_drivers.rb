class AddPrivillageForDrivers < ActiveRecord::Migration
  def up
	CompanyPrivilege.create(:name => "manage_drivers", :description => "Manage Drivers", privilege_classification: "Vehicles")
  end

  def down
  	CompanyPrivilege.find_by_name("manage_drivers").try(:destroy)
  end
end
