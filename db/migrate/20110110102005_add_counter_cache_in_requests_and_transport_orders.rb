class AddCounterCacheInRequestsAndTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :requests, :consignment_contents_count, :integer, :default => 0
    Request.reset_column_information
    Request.all.each do |r|
     Request.update_counters r.id, :consignment_contents_count => r.consignment_contents.length
    end
    add_column :transport_orders, :lr_contents_count, :integer, :default => 0
    TransportOrder.reset_column_information
    Lr.all.each do |lr|
     TransportOrder.update_counters lr.id, :lr_contents_count => lr.lr_contents.length
    end
  end

  def self.down
    remove_column :transport_orders, :lr_contents_count
    remove_column :requests,         :consignment_contents_count
  end
end
