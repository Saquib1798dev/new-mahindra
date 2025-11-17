class AddCustomerRefNumberInvoicePrivilege < ActiveRecord::Migration[5.0]
  def up
    CompanyPrivilege.create(description: 'Can Update Customer Ref Number Invoice', name: 'can_update_customer_ref_number_invoice', privilege_classification: 'File Uploads') unless CompanyPrivilege.where(name: "can_update_customer_ref_number_invoice", privilege_classification: "File Uploads").exists?
  end

  def down
    CompanyPrivilege.where(name: "can_update_customer_ref_number_invoice", description: "Can Update Customer Ref Number Invoice", privilege_classification: "File Uploads").map(&:destroy)
  end
end
