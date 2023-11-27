class AddCompanyPrivilegeForDispatchingConsignments < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'can_dispatch_consignments', description: 'Can dispatch consignments', privilege_classification: 'Consignments')
  end

  def down
  end
end
