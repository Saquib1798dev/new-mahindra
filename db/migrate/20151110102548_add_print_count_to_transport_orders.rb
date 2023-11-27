class AddPrintCountToTransportOrders < ActiveRecord::Migration
  def change
    add_column :transport_orders, :print_count, :integer, default: 0
    add_column :transport_orders, :package_print_count, :integer, default: 0
  end
end
