class AddPickupDistanceAndDeliveryDistanceColumnToTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :pickup_distance, :decimal, :precision => 12, :scale => 3 unless column_exists?(:transport_order_extensions, :pickup_distance) 
    add_column :transport_order_extensions, :delivery_distance, :decimal, :precision => 12, :scale => 3 unless column_exists?(:transport_order_extensions, :delivery_distance) 
  end

  def down
    remove_column :transport_order_extensions, :pickup_distance if column_exists?(:transport_order_extensions, :pickup_distance) 
    remove_column :transport_order_extensions, :delivery_distance if column_exists?(:transport_order_extensions, :delivery_distance) 
  end
end
