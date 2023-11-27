class AddPrivilegeForTag < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'manage_tags', privilege_classification: 'Settings')
    CompanyPrivilege.create(description: 'Can Manage Tags', name: 'manage_tags', privilege_classification: 'Settings') unless cp.present?
    cp = CompanyPrivilege.where(name: 'manage_company_tags', privilege_classification: 'Settings')
    CompanyPrivilege.create(description: 'Can Manage Company Tags', name: 'manage_company_tags', privilege_classification: 'Settings') unless cp.present?
    cp = CompanyPrivilege.where(name: 'manage_facility_tags', privilege_classification: 'Settings')
    CompanyPrivilege.create(description: 'Can Manage Facility Tags', name: 'manage_facility_tags', privilege_classification: 'Settings') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name:['manage_tags', 'manage_company_tags', 'manage_facility_tags'], privilege_classification: 'Settings').map(&:destroy)
  end
end
