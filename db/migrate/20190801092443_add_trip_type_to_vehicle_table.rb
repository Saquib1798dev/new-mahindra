class AddTripTypeToVehicleTable < ActiveRecord::Migration
  def up
    add_column :attached_vehicles, :trip_type, :string unless column_exists?(:attached_vehicles, :trip_type)
  end

  def down
    remove_column :attached_vehicles, :trip_type if column_exists?(:attached_vehicles, :trip_type)
  end
end
