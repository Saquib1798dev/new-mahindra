class AddColumnFuelTypeContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :fuel_location_type, :string unless column_exists?(:contracts,:fuel_location_type)
  end

  def down
  	remove_column :contracts, :fuel_location_type if column_exists?(:contracts,:fuel_location_type)
  end
end
