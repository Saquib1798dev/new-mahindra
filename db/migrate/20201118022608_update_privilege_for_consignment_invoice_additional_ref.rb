class UpdatePrivilegeForConsignmentInvoiceAdditionalRef < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name:"manage_consignment_invoice_additional_ref", privilege_classification: 'Settings').last
    cp.update_attributes!(privilege_classification: 'Consignments') if cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name:"manage_consignment_invoice_additional_ref",privilege_classification: 'Consignments').last
    cp.update_attributes!(privilege_classification: 'Settings') if cp.present?
  end
end
