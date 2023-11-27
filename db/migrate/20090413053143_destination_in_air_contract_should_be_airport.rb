class DestinationInAirContractShouldBeAirport < ActiveRecord::Migration
  def self.up
    rename_column :service_provider_air_contracts, :destination_region_id, :destination_airport_id
  end

  def self.down
    rename_column :service_provider_air_contracts, :destination_airport_id, :destination_region_id
  end
end
