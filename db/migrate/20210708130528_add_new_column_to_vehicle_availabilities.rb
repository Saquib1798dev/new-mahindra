class AddNewColumnToVehicleAvailabilities < ActiveRecord::Migration
  def self.up
    add_column :vehicle_availabilities, :gate_id, :integer                    unless column_exists?(:vehicle_availabilities, :gate_id)
    add_column :vehicle_availabilities, :is_empty, :boolean                   unless column_exists?(:vehicle_availabilities, :is_empty)
    add_column :vehicle_availabilities, :manifest_or_challan_number, :string  unless column_exists?(:vehicle_availabilities, :manifest_or_challan_number)
    add_column :vehicle_availabilities, :document_status, :string             unless column_exists?(:vehicle_availabilities, :document_status)
    add_column :vehicle_availabilities, :vehicle_health_status, :string       unless column_exists?(:vehicle_availabilities, :vehicle_health_status)
    add_column :vehicle_availabilities, :odometer_reading, :string            unless column_exists?(:vehicle_availabilities, :odometer_reading)
    add_column :vehicle_availabilities, :driver_license_valid, :boolean       unless column_exists?(:vehicle_availabilities, :driver_license_valid)
    add_column :vehicle_availabilities, :task_notes, :string                  unless column_exists?(:vehicle_availabilities, :task_notes)
    change_column :vehicle_availabilities, :status, :string, :limit => 30
  end

  def self.down
    remove_column :vehicle_availabilities, :gate_id
    remove_column :vehicle_availabilities, :is_empty
    remove_column :vehicle_availabilities, :manifest_or_challan_number
    remove_column :vehicle_availabilities, :document_status
    remove_column :vehicle_availabilities, :vehicle_health_status
    remove_column :vehicle_availabilities, :odometer_reading
    remove_column :vehicle_availabilities, :driver_license_valid
    remove_column :vehicle_availabilities, :task_notes, :string
    change_column :vehicle_availabilities, :status, :string, :limit => 15
  end
end
