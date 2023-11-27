class AddRoutePlanningStatusColumnLane < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :route_planning_status, :string unless column_exists?(:coordinate_pairs, :route_planning_status)
  end

  def down
  	remove_column :coordinate_pairs, :route_planning_status if column_exists?(:coordinate_pairs, :route_planning_status)
  end
end
