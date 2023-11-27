class AddIsPlannerLanetoCoordinatePairs < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :is_planner_lane, :boolean, default: false
  end

  def down
    remove_column :coordinate_pairs, :is_planner_lane
  end
end
