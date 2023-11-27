class AddColumnsInvoiceToColumnsToInvoices < ActiveRecord::Migration
  def up
    add_column :invoices, :invoice_addressline_1, :string
    add_column :invoices, :invoice_addressline_2, :string
    add_column :invoices, :invoice_addressline_3, :string
    add_column :invoices, :invoice_city, :string, limit: 50
    add_column :invoices, :invoice_state, :string, limit: 50
    add_column :invoices, :invoice_pincode, :string, limit: 8

  end

  def down
    remove_column :invoices, :invoice_addressline_1, :invoice_addressline_2, :invoice_addressline_3, :invoice_city, :invoice_state, :invoice_pincode
  end
end
