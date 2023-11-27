class AddCompanyPrivileges < ActiveRecord::Migration
  def self.up
    add_index  :company_privileges, :id
    CompanyPrivilege.transaction do
      CompanyPrivilege.create!(:name => 'view_initiated_rfps', :description => 'Can view initiated RFPs')
      CompanyPrivilege.create!(:name => 'view_received_rfps', :description => 'Can view received RFPs')
      CompanyPrivilege.create!(:name => 'view_initiated_quotes', :description => 'Can view initiated Quotes')
      CompanyPrivilege.create!(:name => 'view_received_quotes', :description => 'Can view received Quotes')
      CompanyPrivilege.create!(:name => 'view_pickup_requests', :description => 'Can view Pickup Requests')
      CompanyPrivilege.create!(:name => 'manage_manifests', :description => 'Manage Manifests')
      CompanyPrivilege.create!(:name => 'view_customer_invoices', :description => 'Can view Customer Invoices')
      CompanyPrivilege.create!(:name => 'view_vendor_invoices', :description => 'Can view Vendor Invoices')
      CompanyPrivilege.create!(:name => 'view_mediated_invoices', :description => 'Can view Mediated Invoices')
    end
  end

  def self.down
    remove_index :company_privileges, :id
    CompanyPrivilege.transaction do
      CompanyPrivilege.find_by_name('view_initiated_rfps').try(:destroy)
      CompanyPrivilege.find_by_name('view_received_rfps').try(:destroy)
      CompanyPrivilege.find_by_name('view_initiated_quotes').try(:destroy)
      CompanyPrivilege.find_by_name('view_received_quotes').try(:destroy)
      CompanyPrivilege.find_by_name('view_pickup_requests').try(:destroy)
      CompanyPrivilege.find_by_name('manage_manifests').try(:destroy)
      CompanyPrivilege.find_by_name('view_customer_invoices').try(:destroy)
      CompanyPrivilege.find_by_name('view_vendor_invoices').try(:destroy)
      CompanyPrivilege.find_by_name('view_mediated_invoices').try(:destroy)
    end
  end
end
