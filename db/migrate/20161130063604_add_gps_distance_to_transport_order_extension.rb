class AddGpsDistanceToTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions	, :gps_distance, :decimal, :precision => 12, :scale => 3
  end

  def down
  	remove_column	:transport_order_extensions, :gps_distance
  end
end
