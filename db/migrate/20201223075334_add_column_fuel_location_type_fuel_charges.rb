class AddColumnFuelLocationTypeFuelCharges < ActiveRecord::Migration
  def up
  	add_column :fuel_charges, :fuel_location_type, :string unless column_exists?(:fuel_charges,:fuel_location_type)
  end

  def down
  	remove_column :fuel_charges, :fuel_location_type if column_exists?(:fuel_charges,:fuel_location_type)
  end
end
