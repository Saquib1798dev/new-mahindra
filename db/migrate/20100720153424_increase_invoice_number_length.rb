class IncreaseInvoiceNumberLength < ActiveRecord::Migration
  def self.up
    change_column :transport_orders, :invoice_number, :string, :limit => 30
  end

  def self.down
    change_column :transport_orders, :invoice_number, :string, :limit => 20
  end
end
