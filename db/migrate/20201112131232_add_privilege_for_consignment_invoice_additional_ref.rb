class AddPrivilegeForConsignmentInvoiceAdditionalRef < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Consignment Invoice Additional Ref' , name: 'manage_consignment_invoice_additional_ref', privilege_classification: 'Settings')
  end

  def down
    CompanyPrivilege.where(name: 'manage_consignment_invoice_additional_ref', privilege_classification: 'Settings').map(&:destroy)
  end
end
