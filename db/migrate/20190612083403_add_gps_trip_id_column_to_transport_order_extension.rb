class AddGpsTripIdColumnToTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :gps_trip_id, :string
  end

  def down
  	remove_column :transport_order_extensions, :gps_trip_id
  end
end
