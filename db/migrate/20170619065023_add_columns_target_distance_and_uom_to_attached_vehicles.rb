class AddColumnsTargetDistanceAndUomToAttachedVehicles < ActiveRecord::Migration
  def self.up
    add_column :attached_vehicles, :target_distance, :decimal, :precision=>12, :scale=>3 
    add_column :attached_vehicles, :target_distance_uom, :string
  end

  def self.down
    remove_column :attached_vehicles, :target_distance
    remove_column :attached_vehicles, :target_distance_uom
  end
end
