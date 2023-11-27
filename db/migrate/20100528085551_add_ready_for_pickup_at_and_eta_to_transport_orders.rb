class AddReadyForPickupAtAndEtaToTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :ready_for_pickup_at, :datetime
    add_column :transport_orders, :eta, :datetime
  end

  def self.down
    remove_column :transport_orders, :ready_for_pickup_at
    remove_column :transport_orders, :eta
  end
end
