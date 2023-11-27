class AddDriverVehicleToDeliveries < ActiveRecord::Migration
  def self.up
    add_column :deliveries, :driver_name, :string
    add_column :deliveries, :vehicle_number, :string
  end

  def self.down
    remove_column :deliveries, :driver_name
    remove_column :deliveries, :vehicle_number
  end
end
