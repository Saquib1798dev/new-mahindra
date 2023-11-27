class AddIsGenericFlagToLane < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :is_generic_lane, :boolean, :default => false unless column_exists?(:coordinate_pairs, :is_generic_lane)
  end

  def down
    remove_column :coordinate_pairs, :is_generic_lane if column_exists?(:coordinate_pairs, :is_generic_lane)
  end
end
