class AddFeederLane < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :is_feeder_lane, :boolean unless column_exists?(:coordinate_pairs,:is_feeder_lane)
  end

  def down
  	remove_cloumn :coordinate_pairs, :is_feeder_lane if column_exists?(:coordinate_pairs, :is_feeder_lane)
  end
end
