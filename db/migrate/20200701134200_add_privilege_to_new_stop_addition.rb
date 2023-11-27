class AddPrivilegeToNewStopAddition < ActiveRecord::Migration
 def up
   	CompanyPrivilege.create(name: "can_add_new_stop_to_linehaul_trip", description: "Can Add New Stop To Linehaul Trip", privilege_classification: "Manifests") unless CompanyPrivilege.where(name: "can_add_new_stop_to_linehaul_manifest", description: "Can Add New Stop To Linehaul Trip").present?
  end

  def down
  	cp =CompanyPrivilege.where(name: "can_add_new_stop_to_linehaul_manifest", description: "Can Add New Stop To Linehaul Trip")
  	cp.map(&:destroy) if cp.present?
  end
end
