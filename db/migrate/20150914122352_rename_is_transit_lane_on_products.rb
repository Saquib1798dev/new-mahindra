class RenameIsTransitLaneOnProducts < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :is_line_haul_lane, :boolean
    Lane.update_all('is_line_haul_lane = is_transit_lane')
    remove_column :coordinate_pairs, :is_transit_lane
  end

  def down
    add_column :coordinate_pairs, :is_transit_lane, :boolean
    Lane.update_all('is_transit_lane = is_line_haul_lane')
    remove_column :coordinate_pairs, :is_line_haul_lane
  end
end
