class AddProvisionPrivilege < ActiveRecord::Migration
  def self.up
    view_provision_dashboard = CompanyPrivilege.find_by_name("view_provision_dashboard")
    CompanyPrivilege.create!(:name => 'view_provision_dashboard', :description => 'Can view Provision', privilege_classification: 'Provision') if view_provision_dashboard.blank?
    can_close_provision_period = CompanyPrivilege.find_by_name("can_close_provision_period")
    CompanyPrivilege.create!(name: "can_close_provision_period", description: "Can Close Provision Period", privilege_classification: "Provision") if can_close_provision_period.blank?
    can_close_provision_header = CompanyPrivilege.find_by_name("can_close_provision_header")
    CompanyPrivilege.create!(name: "can_post_provision_header", description: "Can Post Provision Header", privilege_classification: "Provision") if can_close_provision_header.blank?
  end

  def self.down
  	CompanyPrivilege.find_by_name('view_provision_dashboard').try(:destroy)
    CompanyPrivilege.find_by_name('can_close_provision_period').try(:destroy)
    CompanyPrivilege.find_by_name('can_post_provision_header').try(:destroy)
  end
end
