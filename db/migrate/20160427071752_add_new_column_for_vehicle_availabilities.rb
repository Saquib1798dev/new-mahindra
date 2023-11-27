class AddNewColumnForVehicleAvailabilities < ActiveRecord::Migration
  def up
  	add_column :vehicle_availabilities, :ref1, :string
  	add_column :vehicle_availabilities, :ref2, :string
  	add_column :vehicle_availabilities, :ref3, :string
  	add_column :vehicle_availabilities, :ref4, :string
  	add_column :vehicle_availabilities, :driver_license_number, :string
  	add_column :vehicle_availabilities, :model_number, :string
  	add_column :vehicle_availabilities, :tyre_number, :string
  end

  def down
  	remove_column :vehicle_availabilities, :ref1
  	remove_column :vehicle_availabilities, :ref2
  	remove_column :vehicle_availabilities, :ref3
  	remove_column :vehicle_availabilities, :ref4
  	remove_column :vehicle_availabilities, :driver_license_number
  	remove_column :vehicle_availabilities, :model_number
  	remove_column :vehicle_availabilities, :tyre_number
  end
end
