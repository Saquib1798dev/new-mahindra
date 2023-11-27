class AddReasonCodeTextToPlannedStop < ActiveRecord::Migration
  def up 
    add_column :planned_stops, :arrival_delay_reason_text, :string unless column_exists?(:planned_stops, :arrival_delay_reason_text)
    add_column :planned_stops, :dock_delay_reason_text, :string unless column_exists?(:planned_stops, :dock_delay_reason_text)
    add_column :planned_stops, :departure_delay_reason_text, :string unless column_exists?(:planned_stops, :departure_delay_reason_text)
  end

  def down
    remove_column :planned_stops, :arrival_delay_reason_text if column_exists?(:planned_stops, :arrival_delay_reason_text)
    remove_column :planned_stops, :dock_delay_reason_text if column_exists?(:planned_stops, :dock_delay_reason_text)
    remove_column :planned_stops, :departure_delay_reason_text if column_exists?(:planned_stops, :departure_delay_reason_text)
  end
end
