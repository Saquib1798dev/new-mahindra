class AddInvoiceValueToConsignmentInvoices < ActiveRecord::Migration
  def self.up
    add_column :consignment_invoices, :invoice_value, :decimal, :precision => 12, :scale => 3
  end

  def self.down
    remove_column :consignment_invoices, :invoice_value
  end
end
