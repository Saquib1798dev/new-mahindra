class AddDeliveryReferencesColumnToTransportOrders < ActiveRecord::Migration
  def up
    add_column :transport_orders, :delivery_ref1, :string unless column_exists?(:transport_orders, :delivery_ref1)
    add_column :transport_orders, :delivery_ref2, :string unless column_exists?(:transport_orders, :delivery_ref2)
  end

  def down
    remove_column :transport_orders, :delivery_ref1 if column_exists?(:transport_orders, :delivery_ref1)
    remove_column :transport_orders, :delivery_ref2 if column_exists?(:transport_orders, :delivery_ref2)
  end
end
