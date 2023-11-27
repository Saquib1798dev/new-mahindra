class AddPrivilegeForForceUnloadConsignmentFromTrip < ActiveRecord::Migration
  def up
  	 CompanyPrivilege.create(name: "can_force_unload_consignment_from_trip", description: "Can force unload consignment from trip", privilege_classification: "Consignments") unless CompanyPrivilege.where(name: "can_force_unload_consignment_from_trip", description: "Can force unload consignment from trip", privilege_classification: "Consignments").present?
  end

  def down
  	cp = CompanyPrivilege.where(name: "can_force_unload_consignment_from_trip", description: "Can force unload consignment from trip", privilege_classification: "Consignments")
  	cp.map(&:destroy) if cp.present?
  end
end
