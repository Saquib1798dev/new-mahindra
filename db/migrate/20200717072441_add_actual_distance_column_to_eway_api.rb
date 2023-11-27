class AddActualDistanceColumnToEwayApi < ActiveRecord::Migration
  def up
    add_column :eway_apis, :actual_distance, :decimal, :precision => 12, :scale => 3 unless column_exists?(:eway_apis, :actual_distance)
  end

  def down
    remove_column :eway_apis, :actual_distance if column_exists?(:eway_apis, :actual_distance)
  end
end
