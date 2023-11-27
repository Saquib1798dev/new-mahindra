class AddCanRateManuallyToTransportOrderExtenstion < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :is_market_vehicle, :boolean, :default => false
  end

  def down
  	remove_column :transport_order_extensions, :is_market_vehicle
  end
end
