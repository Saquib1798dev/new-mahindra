class AddPrivilegeToAddCustomer < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Add Customer To Branch' , name: 'can_add_customer_to_branch', privilege_classification: 'Settings') unless CompanyPrivilege.where(description: 'Can add customer to branch' , name: 'can_add_customer_to_branch', privilege_classification: 'Settings').present?
  end

  def down
    CompanyPrivilege.where(description: 'Can Add Customer To Branch' , name: 'can_add_customer_to_branch', privilege_classification: 'Settings').map(&:destroy)
  end
end
