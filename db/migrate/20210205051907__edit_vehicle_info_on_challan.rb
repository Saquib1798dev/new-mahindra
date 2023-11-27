class EditVehicleInfoOnChallan < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "edit_vehicle_info", description: "Edit Vehicle Info On Challan", privilege_classification: "Manifests")
  end

  def down
  	CompanyPrivilege.find_by_name('edit_vehicle_info').try(:destroy)
  end
end
