class RenameCanForceUnloadConsignmentsDescription < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.where(name: 'can_force_unload_consignments', description: 'Can force unload Consignments', privilege_classification: 'Consignments').last
  	cp.update_attributes!(description: "Can force unload trip") if cp.present?
  end

  def down
  	cp = CompanyPrivilege.where(name: 'can_force_unload_consignments', description: 'Can force unload trip', privilege_classification: 'Consignments').last
  	cp.update_attributes!(description: "Can force unload Consignments") if cp.present?
  end
end
