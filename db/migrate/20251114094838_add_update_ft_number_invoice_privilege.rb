class AddUpdateFtNumberInvoicePrivilege < ActiveRecord::Migration[5.0]
  def up
    CompanyPrivilege.create(
      name: "update_customer_ref_number_invoice",
      description: "Update Customer Ref Number Invoice",
      privilege_classification: 'Freight Billing'
      )
  end

  def down
    CompanyPrivilege.where(
      name: "update_customer_ref_number_invoice",
      description: "Update Customer Ref Number Invoice",
      privilege_classification: "Freight Billing"
    ).map(&:destroy)
  end
end
