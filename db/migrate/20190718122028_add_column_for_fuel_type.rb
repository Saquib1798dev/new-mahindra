class AddColumnForFuelType < ActiveRecord::Migration
  def up
  	add_column :fuel_charges, :fuel_type, :string, :limit => 50
  	add_column :contracts, :fuel_type, :string, :limit => 50
  	Contract.where(set_by_fuel: true).update_all(fuel_type: FuelCharge::DIESEL)
  	FuelCharge.update_all(fuel_type: FuelCharge::DIESEL)
  end

  def down
  	remove_column :fuel_charges, :fuel_type
  	remove_column :contracts, :fuel_type
  end
end
