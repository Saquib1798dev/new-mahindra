class ChangeLineItemsAttributesFromIntegerToFloat < ActiveRecord::Migration
  def self.up
   change_column :quote_response_line_items, :units, :float
   change_column :quote_response_line_items, :total_charge, :float
   change_column :quote_tt_response_line_items, :units, :float
   change_column :quote_tt_response_line_items, :total_charge, :float
  end

  def self.down
   change_column :quote_response_line_items, :units, :integer
   change_column :quote_response_line_items, :total_charge, :integer
   change_column :quote_tt_response_line_items, :units, :integer
   change_column :quote_tt_response_line_items, :total_charge, :integer
  end
end
