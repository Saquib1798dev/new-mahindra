class PrivilegeGroupCleanup < ActiveRecord::Migration

  def change
  	cmp_pg_descriptions = ["Can view challan tab", "View service provider challan", "Can email challan", "Can Add consignment from challan", "Can Edit Vendor on Challan/Secondary LR",
  	 "Can dispatch Challan", "Can create consignments on dispatched challan", "Can edit Vehicle info on challan", "Create consignment from challan", "Can Mark As Market Vehicle"]
  	
  	CompanyPrivilege.where(description: cmp_pg_descriptions).update_all(privilege_classification: "Challans")

  	CompanyPrivilege.where(description: "Can View Vehicle Orders Tab").update_all(privilege_classification:  "Vehicles")

  	CompanyPrivilege.where(description: "Inspect Vehicles").update_all(privilege_classification: "Mobile - Browser")

  	CompanyPrivilege.where(description: "Can Manage Fuel Location").update_all(privilege_classification:  "Settings")

  	CompanyPrivilege.where(description: ["Consignment Entry Form", "Booking Entry Form", "Can putaway store front inventory on handheld"]).map(&:destroy)
  end

end
