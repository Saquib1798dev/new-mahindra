class AddColumnToAttachedVehicle < ActiveRecord::Migration
  def up
    add_column :attached_vehicles, :is_pickup_vehicle,    :boolean, :default => true unless column_exists?(:attached_vehicles, :is_pickup_vehicle)
    add_column :attached_vehicles, :is_feeder_vehicle,    :boolean, :default => true unless column_exists?(:attached_vehicles, :is_feeder_vehicle)
    add_column :attached_vehicles, :is_line_haul_vehicle, :boolean, :default => true unless column_exists?(:attached_vehicles, :is_line_haul_vehicle)
    add_column :attached_vehicles, :is_delivery_vehicle,  :boolean, :default => true unless column_exists?(:attached_vehicles, :is_delivery_vehicle)
  end

  def down
    remove_column :attached_vehicles, :is_pickup_vehicle    if column_exists?(:attached_vehicles, :is_pickup_vehicle)
    remove_column :attached_vehicles, :is_feeder_vehicle    if column_exists?(:attached_vehicles, :is_feeder_vehicle)
    remove_column :attached_vehicles, :is_line_haul_vehicle if column_exists?(:attached_vehicles, :is_line_haul_vehicle)
    remove_column :attached_vehicles, :is_delivery_vehicle  if column_exists?(:attached_vehicles, :is_delivery_vehicle)
  end
end
