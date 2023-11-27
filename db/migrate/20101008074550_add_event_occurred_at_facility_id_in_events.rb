class AddEventOccurredAtFacilityIdInEvents < ActiveRecord::Migration
  def self.up
   add_column :events, :event_location_facility_id, :integer
   add_column :transport_orders, :lane_id, :integer
   add_column :transport_orders, :current_location_facility_id, :integer
  end

  def self.down
   remove_column :transport_orders, :current_location_facility_id
   remove_column :transport_orders, :lane_id
   remove_column :events, :event_location_facility_id
  end
end
