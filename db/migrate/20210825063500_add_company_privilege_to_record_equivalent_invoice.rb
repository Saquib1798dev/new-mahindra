class AddCompanyPrivilegeToRecordEquivalentInvoice < ActiveRecord::Migration
   def up
    cpl = CompanyPrivilege.find_by_name("can_record_equivalent_invoice")
    cpl.update_attributes(name: "can_record_customer_equivalent_invoice",description: "Can Record Customer Equivalent Invoice", privilege_classification: "Freight Billing") if cpl.present?   
    CompanyPrivilege.create(name: "can_record_vendor_equivalent_invoice",description: "Can Record Vendor Equivalent Invoice", privilege_classification: "Freight Billing") unless CompanyPrivilege.find_by_name("can_record_vendor_equivalent_invoice").present?
  end

  def down
    cpl = CompanyPrivilege.find_by_name("can_record_customer_equivalent_invoice")
    cpl.update_attributes(name: "can_record_equivalent_invoice",description: "Can Record Equivalent Invoice", privilege_classification: "Freight Billing") if cpl.present?
    CompanyPrivilege.find_all_by_name(["can_record_vendor_equivalent_invoice"] ).map(&:destroy)
  end
end
