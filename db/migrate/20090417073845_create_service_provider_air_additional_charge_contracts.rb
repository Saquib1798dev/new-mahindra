class CreateServiceProviderAirAdditionalChargeContracts < ActiveRecord::Migration
  def self.up
    create_table :service_provider_air_additional_charge_contracts do |t|
      t.integer :service_provider_id
      t.datetime :validity_starts_at
      t.datetime :validity_ends_at

      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_air_additional_charge_contracts
  end
end
