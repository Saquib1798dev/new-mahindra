class AddColumnsInBarcodedItemsConsignmentsAndSchedules < ActiveRecord::Migration
  def self.up
    add_column :barcoded_items, :received, :boolean
    add_column :transport_orders, :seal_number, :string, :limit => 20
    add_column :transport_orders, :seal_broken, :boolean
    add_column :trip_schedules, :start_time, :string, :limit => 10
    add_column :trip_schedules, :end_time, :string, :limit => 10
  end

  def self.down
    remove_column :barcoded_items, :received
    remove_column :transport_orders, :seal_number
    remove_column :transport_orders, :seal_broken
    remove_column :trip_schedules, :start_time
    remove_column :trip_schedules, :end_time
  end
end
