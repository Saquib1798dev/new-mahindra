class AddCompanyPrivilegeForManagingBranchesAndSecondaryCustomers < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: 'manage_branches', description: 'Can manage branches', privilege_classification: 'Settings')
  	CompanyPrivilege.create(name: 'manage_secondary_customers', description: 'Can manage secondary customers', privilege_classification: 'Settings')
  end

  def down
  end
end
