class AddScheduleRelatedColumnsToPlannedStop < ActiveRecord::Migration
  def up
    add_column :planned_stops, :act_dock_time, :datetime unless column_exists?(:planned_stops, :act_dock_time)
    add_column :planned_stops, :exp_dock_time, :datetime unless column_exists?(:planned_stops, :exp_dock_time)
    add_column :planned_stops, :curr_arrival_time, :datetime unless column_exists?(:planned_stops, :curr_arrival_time)
    add_column :planned_stops, :curr_dock_time, :datetime unless column_exists?(:planned_stops, :curr_dock_time)
    add_column :planned_stops, :curr_departure_time, :datetime unless column_exists?(:planned_stops, :curr_departure_time)
    add_column :planned_stops, :dock_number, :string unless column_exists?(:planned_stops, :dock_number)
    add_column :planned_stops, :d_weight, :decimal, :precision =>12, :scale => 3 unless column_exists?(:planned_stops, :d_weight)
    add_column :planned_stops, :d_volume, :decimal, :precision =>12, :scale => 3 unless column_exists?(:planned_stops, :d_volume)
  end

  def down
    remove_column :planned_stops, :act_dock_time if column_exists?(:planned_stops, :act_dock_time)
    remove_column :planned_stops, :exp_dock_time if column_exists?(:planned_stops, :exp_dock_time)
    remove_column :planned_stops, :curr_arrival_time if column_exists?(:planned_stops, :curr_arrival_time)
    remove_column :planned_stops, :curr_dock_time if column_exists?(:planned_stops, :curr_dock_time)
    remove_column :planned_stops, :curr_departure_time if column_exists?(:planned_stops, :curr_departure_time)
    remove_column :planned_stops, :dock_number, :string if column_exists?(:planned_stops, :dock_number)
    remove_column :planned_stops, :d_weight if column_exists?(:planned_stops, :d_weight)
    remove_column :planned_stops, :d_volume if column_exists?(:planned_stops, :d_volume)
  end
end
