class AddDeliveryRefTypeColumnsToTransportOrders < ActiveRecord::Migration
  def up
    add_column :transport_orders, :delivery_ref1_type, :string unless column_exists?(:transport_orders, :delivery_ref1_type)
    add_column :transport_orders, :delivery_ref2_type, :string unless column_exists?(:transport_orders, :delivery_ref2_type)
  end

  def down
    remove_column :transport_orders, :delivery_ref1_type if column_exists?(:transport_orders, :delivery_ref1_type)
    remove_column :transport_orders, :delivery_ref2_type if column_exists?(:transport_orders, :delivery_ref2_type)
  end
end
