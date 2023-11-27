class AddAnalyticsPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'analytics_consignment_dashboard', :description => 'Can view Consignment Dashboard', privilege_classification: 'Analytics')
    CompanyPrivilege.create!(:name => 'analytics_redirect', :description => 'Has Access to Advance Analytics', privilege_classification: 'Analytics')
  end

  def down
    CompanyPrivilege.find_by_name('analytics_consignment_dashboard').try(:destroy)
    CompanyPrivilege.find_by_name('analytics_redirect').try(:destroy)
  end
end
