class PrivilegeForInvoiceAdditionalRef < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Invoice Additional References' , name: 'manage_invoice_additional_ref', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.where(name: 'manage_invoice_additional_ref', privilege_classification: 'Freight Billing').map(&:destroy)
  end
end
