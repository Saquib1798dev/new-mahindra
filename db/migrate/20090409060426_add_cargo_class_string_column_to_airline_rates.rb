class AddCargoClassStringColumnToAirlineRates < ActiveRecord::Migration
  def self.up
    add_column :airline_rates, :cargo_class, :string
  end

  def self.down
    remove_column :airline_rates, :cargo_class
  end
end
