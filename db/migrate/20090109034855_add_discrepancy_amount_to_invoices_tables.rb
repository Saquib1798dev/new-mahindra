class AddDiscrepancyAmountToInvoicesTables < ActiveRecord::Migration
  def self.up
    add_column :invoices, :discrepancy_amount, :string
    add_column :invoice_lr_items, :discrepancy_amount, :string
  end

  def self.down
    remove_column :invoices, :discrepancy_amount
    remove_column :invoice_lr_items, :discrepancy_amount
  end
end
