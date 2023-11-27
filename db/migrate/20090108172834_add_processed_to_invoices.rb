class AddProcessedToInvoices < ActiveRecord::Migration
  def self.up
    add_column :invoices, :is_processed, :boolean
  end

  def self.down
    remove_column :invoices, :is_processed
  end
end
