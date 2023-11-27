class AddColumnArrivalDockAndDepartureDelayReasonIdInPlannedStops < ActiveRecord::Migration
  def up
    add_column :planned_stops, :arrival_delay_reason_id, :integer, default: nil unless column_exists?(:planned_stops, :arrival_delay_reason_id)
    add_column :planned_stops, :dock_delay_reason_id, :integer, default: nil unless column_exists?(:planned_stops, :dock_delay_reason_id)
    add_column :planned_stops, :departure_delay_reason_id, :integer, default: nil unless column_exists?(:planned_stops, :departure_delay_reason_id)
  end

  def down
    remove_column :planned_stops, :arrival_delay_reason_id if column_exists?(:planned_stops, :arrival_delay_reason_id)
    remove_column :planned_stops, :dock_delay_reason_id if column_exists?(:planned_stops, :dock_delay_reason_id)
    remove_column :planned_stops, :departure_delay_reason_id if column_exists?(:planned_stops, :departure_delay_reason_id)
  end
end
