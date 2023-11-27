class AddUnitWeightInProducts < ActiveRecord::Migration
  def self.up
    add_column :products, :unit_weight, :float
    add_column :products, :unit_weight_measure, :string, :limit => 10
  end

  def self.down
    remove_column :products, :unit_weight
    remove_column :products, :unit_weight_measure
  end
end
