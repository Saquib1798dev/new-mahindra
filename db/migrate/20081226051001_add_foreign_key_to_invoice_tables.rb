class AddForeignKeyToInvoiceTables < ActiveRecord::Migration
  def self.up
    add_column :invoice_lr_items, :invoice_id, :integer
    add_column :invoice_lr_charge_items, :invoice_lr_item_id, :integer
  end

  def self.down
    remove_column :invoice_lr_items, :invoice_id
    remove_column :invoice_lr_charge_items, :invoice_lr_item_id
  end
end
