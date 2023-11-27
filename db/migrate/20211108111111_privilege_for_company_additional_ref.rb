class PrivilegeForCompanyAdditionalRef < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Company Additional References' , name: 'manage_company_additional_ref', privilege_classification: 'Settings')
  end

  def down
    CompanyPrivilege.where(name: 'manage_company_additional_ref', privilege_classification: 'Settings').map(&:destroy)
  end
end
