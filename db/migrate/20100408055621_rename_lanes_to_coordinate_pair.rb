class RenameLanesToCoordinatePair < ActiveRecord::Migration
  def self.up
    rename_table :lanes, :coordinate_pairs
    add_column   :coordinate_pairs, :type, :string, :limit => 20
    add_column   :coordinate_pairs, :map_distance, :float, :default => 0.0
    CoordinatePair.update_all(:type => 'Lane')
  end

  def self.down
    remove_column :coordinate_pairs, :map_distance
    remove_column :coordinate_pairs, :type
    rename_table  :coordinate_pairs, :lanes
  end
end
