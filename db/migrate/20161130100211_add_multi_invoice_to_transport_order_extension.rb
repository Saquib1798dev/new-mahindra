class AddMultiInvoiceToTransportOrderExtension < ActiveRecord::Migration
  def self.up
  	add_column :transport_order_extensions, :multi_invoice, :boolean, :default => false
  end

  def self.down
  	remove_column :transport_order_extensions, :multi_invoice
  end
end
