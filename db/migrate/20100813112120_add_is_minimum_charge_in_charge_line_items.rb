class AddIsMinimumChargeInChargeLineItems < ActiveRecord::Migration
  def self.up
    add_column :charge_line_items, :is_minimum_charge, :boolean, :default => false
  end

  def self.down
    remove_column :charge_line_items, :is_minimum_charge
  end
end
