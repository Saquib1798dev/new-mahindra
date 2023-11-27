class AddCompanyPrivilegeForForceUnloadingLrs < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'can_force_unload_consignments', description: 'Can force unload Consignments', privilege_classification: 'Consignments')
  end

  def down
  end
end
