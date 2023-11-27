class AddReferenceColumnForTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :delivery_ref1, :string unless column_exists?(:transport_order_extensions, :delivery_ref1) 
    add_column :transport_order_extensions, :delivery_ref1_type, :string unless column_exists?(:transport_order_extensions, :delivery_ref1_type) 
    add_column :transport_order_extensions, :delivery_ref2, :string unless column_exists?(:transport_order_extensions, :delivery_ref2) 
    add_column :transport_order_extensions, :delivery_ref2_type, :string unless column_exists?(:transport_order_extensions, :delivery_ref2_type) 
  end

  def down
    remove_column :transport_order_extensions, :delivery_ref1 if column_exists?(:transport_order_extensions, :delivery_ref1) 
    remove_column :transport_order_extensions, :delivery_ref1_type if column_exists?(:transport_order_extensions, :delivery_ref1_type) 
    remove_column :transport_order_extensions, :delivery_ref2 if column_exists?(:transport_order_extensions, :delivery_ref2) 
    remove_column :transport_order_extensions, :delivery_ref2_type if column_exists?(:transport_order_extensions, :delivery_ref2_type) 
  end
end
