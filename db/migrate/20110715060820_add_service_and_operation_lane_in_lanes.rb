class AddServiceAndOperationLaneInLanes < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :is_service_lane, :boolean, :default => true
    add_column :coordinate_pairs, :is_operation_lane, :boolean, :default => true
  end

  def self.down
    remove_column :coordinate_pairs, :is_service_lane
    remove_column :coordinate_pairs, :is_operation_lane
  end
end
