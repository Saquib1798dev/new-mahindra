class ManageProvisionPrivilegeForProvision < ActiveRecord::Migration
  def self.up
    manage_provision_detail = CompanyPrivilege.find_by_name("manage_provision_detail")
    CompanyPrivilege.create!(:name => 'manage_provision_detail', :description => 'Can Manage Provision Detail', privilege_classification: 'Provision') if manage_provision_detail.blank?
  end

  def self.down
    CompanyPrivilege.find_by_name('manage_provision_detail').try(:destroy)
  end
end
