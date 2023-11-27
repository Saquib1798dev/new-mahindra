class AddAutoPlanningRequiresToLanes < ActiveRecord::Migration

  def self.up
  	#add_column :coordinate_pairs, :route_planning_required, :boolean, :default => false unless column_exists?(:coordinate_pairs,:route_planning_required)

  end

  def self.down
  	remove_column :coordinate_pairs, :route_planning_required if column_exists?(:coordinate_pairs,:route_planning_required)
  end

end
