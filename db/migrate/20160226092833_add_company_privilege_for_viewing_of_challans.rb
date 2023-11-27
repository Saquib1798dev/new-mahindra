class AddCompanyPrivilegeForViewingOfChallans < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'view_challan_tab', description: 'Can view challan tab', privilege_classification: 'Consignments')
  end

  def down
  end
end
