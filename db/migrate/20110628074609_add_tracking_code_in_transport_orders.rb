class AddTrackingCodeInTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :tracking_hash, :string, :limit => 21
    TransportOrder.find_all_by_shipper_id(974).each do |transport_order|
      transport_order.set_tracking_hash
      transport_order.save(false)
    end
    add_index :transport_orders, :tracking_hash
  end

  def self.down
    remove_index  :transport_orders, :tracking_hash
    remove_column :transport_orders, :tracking_hash
  end
end
