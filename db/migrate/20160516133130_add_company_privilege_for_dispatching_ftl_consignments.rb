class AddCompanyPrivilegeForDispatchingFtlConsignments < ActiveRecord::Migration
  def up
  	CompanyPrivilege.where(name: 'can_dispatch_consignments').first.update_attributes(name: 'can_dispatch_part_load_consignments', description: 'Can dispatch part load consignments')
  	CompanyPrivilege.create(name: 'can_dispatch_ftl_consignments', description: 'Can dispatch FTL consignments', privilege_classification: 'Consignments')
  end

  def down
  end
end
