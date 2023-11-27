class AddFixedChargeRatingRule < ActiveRecord::Migration
  def up
  	add_column :rating_rules, :fixed_charges, :decimal, :precision => 12, :scale => 3
  	add_column :charge_line_items, :fixed_charge, :decimal, :precision => 12, :scale => 3
  end

  def down
  	remove_column :rating_rules, :fixed_charges
  	remove_column :charge_line_items, :fixed_charge
  end
end
