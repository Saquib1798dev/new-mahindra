class AddColumnOperationReferenceToTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :ops_reference, :string unless column_exists?(:transport_order_extensions, :ops_reference)
  end

  def down
    remove_column :transport_order_extensions, :ops_reference if column_exists?(:transport_order_extensions, :ops_reference)
  end
end
