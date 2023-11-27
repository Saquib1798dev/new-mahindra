class AddPrivilegeForInvoiceCreation < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "can_create_customer_invoice", :description => "Can Create Customer Invoice", privilege_classification: "Freight Billing")
    CompanyPrivilege.create(:name => "can_create_vendor_invoice", :description => "Can Create Vendor Invoice", privilege_classification: "Freight Billing")
  end

  def down
    CompanyPrivilege.find_by_name("can_create_customer_invoice").try(:destroy)
    CompanyPrivilege.find_by_name("can_create_vendor_invoice").try(:destroy)
  end
end
