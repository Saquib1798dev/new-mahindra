class AddNewPrivilegeToManageVendors < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can View Vendors' , name: 'can_view_vendors', privilege_classification: 'Settings') unless CompanyPrivilege.where(description: 'Can View Vendors' , name: 'can_view_vendors', privilege_classification: 'Settings').present?
    CompanyPrivilege.create(description: 'Can Manage Vendor Facilities' , name: 'can_manage_vendor_facilities', privilege_classification: 'Settings') unless CompanyPrivilege.where(description: 'Can Manage Vendor Facilities' , name: 'can_manage_vendor_facilities', privilege_classification: 'Settings').present?
    CompanyPrivilege.create(description: 'Can Manage Vendor Subscription' , name: 'can_manage_vendor_subscription', privilege_classification: 'Settings') unless CompanyPrivilege.where(description: 'Can Manage Vendor Subscription' , name: 'can_manage_vendor_subscription', privilege_classification: 'Settings').present?
    CompanyPrivilege.create(description: 'Can View Vendor Subscription' , name: 'can_view_vendor_subscription', privilege_classification: 'Settings') unless CompanyPrivilege.where(description: 'Can View Vendor Subscription' , name: 'can_view_vendor_subscription', privilege_classification: 'Settings').present?
  end

  def down
    cp = CompanyPrivilege.where(name: ['can_view_vendors','can_manage_vendor_facilities','can_manage_vendor_subscription','can_view_vendor_subscription'], privilege_classification: 'Settings')
    cp.map(&:destroy) if cp.present?
  end
end
