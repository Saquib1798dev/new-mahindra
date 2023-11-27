class ChangeEditVehicleInfoChallanPrivilege < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.find_by_name('edit_vehicle_info')
  	cp.update_attributes(description: "Can Edit Vehicle Info On Challan")
  end

  def down
  	cp = CompanyPrivilege.find_by_name('edit_vehicle_info')
  	cp.update_attributes(description: "Edit Vehicle Info On Challan")
  end
end
