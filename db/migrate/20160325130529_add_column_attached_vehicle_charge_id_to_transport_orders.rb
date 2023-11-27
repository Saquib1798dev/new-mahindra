class AddColumnAttachedVehicleChargeIdToTransportOrders < ActiveRecord::Migration
  def change
    add_column :transport_orders, :attached_vehicle_order_id, :integer
  end
end
