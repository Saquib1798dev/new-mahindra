class AddEtaColumnsToManifestStop < ActiveRecord::Migration
  def up
    add_column :manifest_stops, :vehicle_reached_eta, :datetime unless column_exists?(:manifest_stops, :vehicle_reached_eta)
    add_column :manifest_stops, :vehicle_left_eta, :datetime unless column_exists?(:manifest_stops, :vehicle_left_eta)
    add_column :manifest_stops, :vehicle_reached_actual_time, :datetime unless column_exists?(:manifest_stops, :vehicle_reached_actual_time)
    add_column :manifest_stops, :vehicle_left_actual_time, :datetime unless column_exists?(:manifest_stops, :vehicle_left_actual_time)
  end

  def down
    remove_column :manifest_stops, :vehicle_reached_eta if column_exists?(:manifest_stops, :vehicle_reached_eta)
    remove_column :manifest_stops, :vehicle_left_eta if column_exists?(:manifest_stops, :vehicle_left_eta)
    remove_column :manifest_stops, :vehicle_reached_actual_time if column_exists?(:manifest_stops, :vehicle_reached_actual_time)
    remove_column :manifest_stops, :vehicle_left_actual_time if column_exists?(:manifest_stops, :vehicle_left_actual_time)
  end

end
