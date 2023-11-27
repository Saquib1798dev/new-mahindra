class AddAttachedVehicleToChallan < ActiveRecord::Migration
  def change
    add_column :transport_orders, :attached_vehicle_id, :integer
  end
end
