class AddNewColumnToLane < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :transit_points_extended, :boolean unless column_exists?(:coordinate_pairs, :transit_points_extended)
  end

  def down
    remove_column :coordinate_pairs, :transit_points_extended if column_exists?(:coordinate_pairs, :transit_points_extended)
  end
end
