class VehicleAvailabilityIdInRequests < ActiveRecord::Migration
  def self.up
    add_column :requests, :vehicle_availability_id, :integer
  end

  def self.down
    remove_column :requests, :vehicle_availability_id
  end
end
