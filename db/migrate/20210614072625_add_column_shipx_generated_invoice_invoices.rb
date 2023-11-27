class AddColumnShipxGeneratedInvoiceInvoices < ActiveRecord::Migration
  def self.up
    add_column :invoices, :is_shipx_generated_invoice, :boolean, :default => true unless column_exists?(:invoices, :is_shipx_generated_invoice)
  end

  def self.down
    remove_column :invoices, :is_shipx_generated_invoice if column_exists?(:invoices, :is_shipx_generated_invoice)
  end
end
