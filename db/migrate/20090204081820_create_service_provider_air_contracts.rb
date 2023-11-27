class CreateServiceProviderAirContracts < ActiveRecord::Migration
  def self.up
    create_table :service_provider_air_contracts do |t|
      t.integer :airline_id
      t.float :basic_freight
      t.float :ninty_five_basic_freight
      t.integer :region_id
      t.float :rate_discount_to_transtech
      t.float :weight_cutoff_for_spot_rate
      t.text :fine_print

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_air_contracts
  end
end
