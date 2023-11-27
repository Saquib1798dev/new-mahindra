class UpdatePrivilegeForInvoiceAdditionalRef < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'manage_invoice_additional_ref', privilege_classification: 'Consignments').last
    cp.update_attributes!(privilege_classification: 'Freight Billing') if cp.present?
  end

  def down
    cp = CompanyPrivilege.where(name:"manage_invoice_additional_ref",privilege_classification: 'Freight Billing').last
    cp.update_attributes!(privilege_classification: 'Consignments') if cp.present?
  end
end
