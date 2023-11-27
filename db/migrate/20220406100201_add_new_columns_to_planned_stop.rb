class AddNewColumnsToPlannedStop < ActiveRecord::Migration
  def up
    add_column :planned_stops, :act_gate_in_time, :datetime  unless column_exists?(:planned_stops, :act_gate_in_time)
    add_column :planned_stops, :act_gate_out_time, :datetime unless column_exists?(:planned_stops, :act_gate_out_time)
    add_column :planned_stops, :act_dock_out_time, :datetime unless column_exists?(:planned_stops, :act_dock_out_time)
  end

  def down
    remove_column :planned_stops, :act_gate_in_time, :datetime  if column_exists?(:planned_stops, :act_gate_in_time)
    remove_column :planned_stops, :act_gate_out_time, :datetime if column_exists?(:planned_stops, :act_gate_out_time)
    remove_column :planned_stops, :act_dock_out_time, :datetime if column_exists?(:planned_stops, :act_dock_out_time)
  end
end
