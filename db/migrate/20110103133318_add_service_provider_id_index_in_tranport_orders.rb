class AddServiceProviderIdIndexInTranportOrders < ActiveRecord::Migration
  def self.up
    add_index :transport_orders, :service_provider_id
  end

  def self.down
    remove_index :transport_orders, :service_provider_id
  end
end
