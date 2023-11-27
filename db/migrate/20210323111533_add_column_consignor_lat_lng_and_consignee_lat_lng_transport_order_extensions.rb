class AddColumnConsignorLatLngAndConsigneeLatLngTransportOrderExtensions < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :consignor_lat_lng, :string unless column_exists?(:transport_order_extensions, :consignor_lat_lng)
  	add_column :transport_order_extensions, :consignee_lat_lng, :string unless column_exists?(:transport_order_extensions, :consignee_lat_lng)
  end

  def down
  	remove_column :transport_order_extensions, :consignor_lat_lng if column_exists?(:transport_order_extensions, :consignor_lat_lng) 
    remove_column :transport_order_extensions, :consignee_lat_lng if column_exists?(:transport_order_extensions, :consignee_lat_lng) 
  end
end
