class AddConsignmentValueToTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :consignment_value, :string, :limit => 10
  end

  def self.down
    remove_column :transport_orders, :consignment_value
  end
end
