class ModifyUnitChargeTypeFromIntegerToFloat < ActiveRecord::Migration
  def self.up
    remove_column :quote_response_line_items, :unit_charge
    remove_column :quote_tt_response_line_items, :unit_charge

    add_column :quote_response_line_items, :unit_charge, :float
    add_column :quote_tt_response_line_items, :unit_charge, :float
  end

  def self.down
  end
end
