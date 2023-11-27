class AddTransitTimeExtendedToLane < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :transit_time_extended, :boolean  unless column_exists?(:coordinate_pairs, :transit_time_extended)
  end

  def down
    remove_column :coordinate_pairs, :transit_time_extended if column_exists?(:coordinate_pairs, :transit_time_extended)
  end
end
