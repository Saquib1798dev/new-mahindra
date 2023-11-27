class AddPrivilegeToMarkInvoiceAsNotPublishedToCustomerOrVendor < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(:name => 'can_mark_invoice_not_published_to_customer_or_vendor', :description => 'Can Mark Invoice Not Published to Customer or Vendor', privilege_classification: 'Freight Billing')
  end

  def down
    CompanyPrivilege.find_by_name('can_mark_invoice_not_published_to_customer_or_vendor').try(:destroy)
  end
end
