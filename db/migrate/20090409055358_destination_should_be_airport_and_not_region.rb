class DestinationShouldBeAirportAndNotRegion < ActiveRecord::Migration
  def self.up
    rename_column :airline_rates, :destination_region_id, :destination_airport_id
  end

  def self.down
    rename_column :airline_rates, :destination_airport_id, :destination_region_id
  end
end
