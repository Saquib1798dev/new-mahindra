class MoveRoutePlanningRequiredToLanePlanning < ActiveRecord::Migration
  def up
  	remove_column :coordinate_pairs, :route_planning_required if column_exists?(:coordinate_pairs,:route_planning_required)
    add_column :lane_planning_attributes, :route_planning_required, :boolean, :default => false unless column_exists?(:lane_planning_attributes, :route_planning_required)
  end

  def down
    remove_column :lane_planning_attributes, :route_planning_required if column_exists?(:lane_planning_attributes, :route_planning_required)
  end
end
