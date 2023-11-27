class MakeDriverNameStringInVehicleAvailabilities < ActiveRecord::Migration
  def self.up
    change_column :vehicle_availabilities, :driver_name, :string, :limit => 50
    change_column :vehicle_availabilities, :driver_mobile_number, :string, :limit => 20
  end

  def self.down
    change_column :vehicle_availabilities, :driver_name, :integer
    change_column :vehicle_availabilities, :driver_mobile_number, :integer
  end
end
