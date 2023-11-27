class AddDockNumberToPlannedStops < ActiveRecord::Migration
  def up
    add_column :planned_stops, :dock_number, :string unless column_exists?(:planned_stops, :dock_number)
  end

  def down
    remove_column :planned_stops, :dock_number if column_exists?(:planned_stops, :dock_number)
  end
end