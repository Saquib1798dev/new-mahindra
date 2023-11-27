class AddRegionInLanes < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :origin_region_radius, :integer
    add_column :coordinate_pairs, :destination_region_radius, :integer
    add_column :coordinate_pairs, :should_consider_enroute_locations, :boolean, :default => true
  end

  def self.down
    remove_column :coordinate_pairs, :origin_region_radius
    remove_column :coordinate_pairs, :destination_region_radius
    remove_column :coordinate_pairs, :should_consider_enroute_locations
  end
end
