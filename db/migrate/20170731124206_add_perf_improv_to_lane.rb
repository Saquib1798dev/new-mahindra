class AddPerfImprovToLane < ActiveRecord::Migration
  def change
    add_column :coordinate_pairs, :origin_city, :string, limit: 50
    add_column :coordinate_pairs, :origin_state, :string, limit: 50
    add_column :coordinate_pairs, :destination_city, :string, limit: 50
    add_column :coordinate_pairs, :destination_state, :string, limit: 50
    add_column :coordinate_pairs, :lane_priority, :string, limit: 32
  end
end
