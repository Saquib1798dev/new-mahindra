class AddColumnConsiderDistanceBetweenStopsToLane < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :consider_aggregate_stop_distance, :boolean, default: false unless column_exists?(:coordinate_pairs, :consider_aggregate_stop_distance) 
  end

  def down
    remove_column :coordinate_pairs, :consider_aggregate_stop_distance if column_exists?(:coordinate_pairs, :consider_aggregate_stop_distance) 
  end
end
