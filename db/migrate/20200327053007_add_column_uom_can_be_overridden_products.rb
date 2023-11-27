class AddColumnUomCanBeOverriddenProducts < ActiveRecord::Migration
  def self.up
    add_column :products, :uom_can_be_overridden, :boolean, :default => false unless column_exists?(:products, :uom_can_be_overridden)
  end

  def self.down
    remove_column :products, :uom_can_be_overridden 
  end
end
