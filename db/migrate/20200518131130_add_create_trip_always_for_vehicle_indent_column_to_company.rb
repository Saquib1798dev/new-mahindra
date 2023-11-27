class AddCreateTripAlwaysForVehicleIndentColumnToCompany < ActiveRecord::Migration
  def up
  	add_column :companies, :create_trip_always_for_vehicle_indent, :boolean, default: false unless column_exists?(:companies, :create_trip_always_for_vehicle_indent)
  end

  def down
  	remove_column :companies, :create_trip_always_for_vehicle_indent if column_exists?(:companies, :create_trip_always_for_vehicle_indent)
  end
end
