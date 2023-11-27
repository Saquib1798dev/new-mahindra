class AddGstNumberToTransportOrderExtension < ActiveRecord::Migration
  def self.up
  	unless column_exists?(:transport_order_extensions, :gst_number)
    add_column :transport_order_extensions, :gst_number, :string
    end
  end

  def self.down
  	if column_exists?(:transport_order_extensions, :gst_number)
    remove_column :transport_order_extensions, :gst_number
    end
  end
end
