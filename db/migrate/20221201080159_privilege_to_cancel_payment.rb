class PrivilegeToCancelPayment < ActiveRecord::Migration
def up
   cpr = CompanyPrivilege.where(:name => "can_cancel_paid_customer_receipts", :description => "Can Cancel Paid Customer Receipts", privilege_classification: "Payments")
   CompanyPrivilege.create(:name => "can_cancel_paid_customer_receipts", :description => "Can Cancel Paid Customer Receipts", privilege_classification: "Payments") unless cpr.present?
   cpv = CompanyPrivilege.where(:name => "can_cancel_paid_vendor_payments", :description => "Can Cancel Paid Vendor Payments", privilege_classification: "Payments")
   CompanyPrivilege.create(:name => "can_cancel_paid_vendor_payments", :description => "Can Cancel Paid Vendor Payments", privilege_classification: "Payments") unless cpv.present?
  end

  def down
   CompanyPrivilege.find_by_name("can_cancel_paid_customer_receipts").try(:destroy)
   CompanyPrivilege.find_by_name("can_cancel_paid_vendor_payments").try(:destroy)
  end
end
