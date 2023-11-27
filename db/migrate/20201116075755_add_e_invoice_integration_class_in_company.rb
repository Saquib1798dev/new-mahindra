class AddEInvoiceIntegrationClassInCompany < ActiveRecord::Migration
  def up
  	add_column :companies, :e_invoice_integration_class, :string unless column_exists?(:companies, :e_invoice_integration_class)
  end

  def down
  	remove_column :companies, :e_invoice_integration_class if column_exists?(:companies, :e_invoice_integration_class)
  end
end
