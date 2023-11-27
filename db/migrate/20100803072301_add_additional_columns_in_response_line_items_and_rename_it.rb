class AddAdditionalColumnsInResponseLineItemsAndRenameIt < ActiveRecord::Migration
  def self.up
    rename_table  :response_line_items, :charge_line_items
    add_column    :charge_line_items, :estimated_units, :float
    rename_column :charge_line_items, :response_id, :chargeable_id
    add_column    :charge_line_items, :chargeable_type, :string, :limit => 40
    ChargeLineItem.transaction do
      ChargeLineItem.update_all({:chargeable_type => 'Response'}, {})
    end
  end

  def self.down
    remove_column :charge_line_items, :chargeable_type
    rename_column :charge_line_items, :chargeable_id, :response_id
    remove_column :charge_line_items, :estimated_units
    rename_table  :charge_line_items, :response_line_items
  end
end
