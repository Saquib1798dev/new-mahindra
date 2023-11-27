class AddIsTransitLaneToLanes < ActiveRecord::Migration
  def change
    add_column :coordinate_pairs, :is_transit_lane, :boolean
  end
end
