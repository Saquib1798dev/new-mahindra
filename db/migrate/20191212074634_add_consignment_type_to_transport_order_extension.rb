class AddConsignmentTypeToTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :consignment_type, :string
  end

  def down
  	remove_column :transport_order_extensions, :consignment_type
  end
end
