class AddRecomputeLane < ActiveRecord::Migration
  def self.up
  	add_column :coordinate_pairs, :recompute_transit_time_for_pick_branch, :boolean      unless column_exists?(:coordinate_pairs, :recompute_transit_time_for_pick_branch)
  	add_column :coordinate_pairs, :recompute_transit_time_for_delivery_branch, :boolean  unless column_exists?(:coordinate_pairs, :recompute_transit_time_for_delivery_branch)
  end

  def self.down
  	remove_column :coordinate_pairs, :recompute_transit_time_for_pick_branch      if column_exists?(:coordinate_pairs, :recompute_transit_time_for_pick_branch)
  	remove_column :coordinate_pairs, :recompute_transit_time_for_delivery_branch  if column_exists?(:coordinate_pairs, :recompute_transit_time_for_delivery_branch)
  end
end
