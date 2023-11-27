class RemoveCargoClassTable < ActiveRecord::Migration
  def self.up
    drop_table :cargo_classes
    remove_column :airline_rates, :cargo_class_id
  end

  def self.down
  end
end
