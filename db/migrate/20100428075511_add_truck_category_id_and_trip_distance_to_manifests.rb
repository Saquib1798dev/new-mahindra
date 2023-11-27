class AddTruckCategoryIdAndTripDistanceToManifests < ActiveRecord::Migration
  def self.up
    add_column :manifests, :truck_category_id, :integer
    add_column :manifests, :trip_distance,     :integer
  end

  def self.down
    remove_column :manifests, :truck_category_id
    remove_column :manifests, :trip_distance
  end
end
