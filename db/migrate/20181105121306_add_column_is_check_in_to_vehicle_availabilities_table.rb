class AddColumnIsCheckInToVehicleAvailabilitiesTable < ActiveRecord::Migration
  def up
    add_column :vehicle_availabilities, :is_check_in, :boolean, default: nil unless column_exists?(:vehicle_availabilities, :is_check_in)
  end

  def down
    remove_column :vehicle_availabilities, :is_check_in if column_exists?(:vehicle_availabilities, :is_check_in)
  end
end
