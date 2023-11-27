class AdditionOfFuelChargesToContracts < ActiveRecord::Migration
  def up
    add_column :contracts, :set_by_fuel, :boolean, :default => false
    add_column :contracts, :base_fuel_price, :decimal, :precision => 12, :scale => 3
    add_column :contracts, :upper_rate_revision_point, :decimal, :precision => 12, :scale => 3
    add_column :contracts, :lower_rate_revision_point, :decimal, :precision => 12, :scale => 3
    add_column :contracts, :upper_rate_revision_val, :decimal, :precision => 12, :scale => 3
    add_column :contracts, :lower_rate_revision_val, :decimal, :precision => 12, :scale => 3
    add_column :contracts, :revision_unit, :string
    add_column :contracts, :fuel_location_id, :integer
  end

  def down
    remove_column :contracts, :set_by_fuel
    remove_column :contracts, :base_fuel_price
    remove_column :contracts, :upper_rate_revision_point
    remove_column :contracts, :lower_rate_revision_point
    remove_column :contracts, :upper_rate_revision_val
    remove_column :contracts, :lower_rate_revision_val
    remove_column :contracts, :revision_unit
    remove_column :contracts, :fuel_location_id
  end
end
