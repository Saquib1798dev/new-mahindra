class AddCompanyPriviledgesInternalInvoices < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can View Internal Invoices', name: 'view_internal_invoices', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "view_internal_invoices").exists?
    CompanyPrivilege.create(description: 'Can Edit Internal Invoices', name: 'can_edit_internal_invoice', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_edit_internal_invoice").exists?
  end

  def down
    CompanyPrivilege.where(name: "view_internal_invoices", description: "Can View Internal Invoices", privilege_classification: "Freight Billing").map(&:destroy)
    CompanyPrivilege.where(name: "can_edit_internal_invoice", description: "Can Edit Internal Invoices", privilege_classification: "Freight Billing").map(&:destroy)
  end
end
