class AddColumnComputeExpectedTripDistanceInLanePlanningAttr < ActiveRecord::Migration
  def up
  	add_column :lane_planning_attributes, :compute_trip_distance, :boolean, :default => false
  end

  def down
  	remove_column :lane_planning_attributes, :compute_trip_distance
  end
end
