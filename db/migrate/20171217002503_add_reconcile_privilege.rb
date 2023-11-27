class AddReconcilePrivilege < ActiveRecord::Migration
  def self.up
  	CompanyPrivilege.create!(:name => 'view_customer_reconcile', :description => 'Can view Customer Reconciliation', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create!(:name => 'view_vendor_reconcile', :description => 'Can view Vendor Reconciliation',privilege_classification: 'Freight Billing')
  end

  def self.down
  	CompanyPrivilege.find_by_name('view_customer_reconcile').try(:destroy)
    CompanyPrivilege.find_by_name('view_vendor_reconcile').try(:destroy)
  end
end
