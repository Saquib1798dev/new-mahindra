class AddDriverMobileNumberColumnToTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :driver_mobile_number, :string, :limit => 20 unless column_exists?(:transport_order_extensions, :driver_mobile_number) 
  end

  def down
    remove_column :transport_order_extensions, :driver_mobile_number if column_exists?(:transport_order_extensions, :driver_mobile_number) 
  end
end
