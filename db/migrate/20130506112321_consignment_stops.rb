class ConsignmentStops < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :service_lane_id, :integer
    add_column :transport_orders, :last_known_transit_point_id, :integer
    add_column :stop_sequences, :is_transit_point, :boolean
  end

  def self.down
    remove_column :transport_orders, :service_lane_id
    remove_column :transport_orders, :last_known_transit_point_id
    remove_column :stop_sequences, :is_transit_point
  end
end
