class AddIsClosedFlagToTransportOrders < ActiveRecord::Migration
  def self.up
  	add_column :transport_orders, :is_closed, :boolean
  end

  def self.down
    remove_column :transport_orders, :is_closed
  end
end