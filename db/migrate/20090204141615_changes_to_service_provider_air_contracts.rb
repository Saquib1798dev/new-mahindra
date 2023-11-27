class ChangesToServiceProviderAirContracts < ActiveRecord::Migration
  def self.up
    change_table :service_provider_air_contracts do |t|
      t.integer :origin_airport_id
      t.rename :region_id, :destination_region_id
      t.remove :rate_discount_to_transtech
      t.rename :basic_freight, :basic_freight_discount_to_transtech
      t.rename :ninty_five_basic_freight, :ninty_five_incentive_to_transtech
    end
  end

  def self.down
  end
end
