class AddBranchIds < ActiveRecord::Migration
  def self.up
  	add_column :transport_order_extensions, :pickup_service_lane_id, :integer   unless column_exists?(:transport_order_extensions, :pickup_service_lane_id)
  	add_column :transport_order_extensions, :delivery_service_lane_id, :integer unless column_exists?(:transport_order_extensions, :delivery_service_lane_id)
  end

  def self.down
  	remove_column :transport_order_extensions, :pickup_service_lane_id   if column_exists?(:transport_order_extensions, :pickup_service_lane_id)
  	remove_column :transport_order_extensions, :delivery_service_lane_id if column_exists?(:transport_order_extensions, :delivery_service_lane_id)
  end
end
