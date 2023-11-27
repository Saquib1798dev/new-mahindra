class CreateServiceProviderAirPickupDropCharges < ActiveRecord::Migration
  def self.up
    create_table :service_provider_air_pickup_drop_charges do |t|
      t.integer :service_provider_air_additional_charge_contract_id
      t.integer :locality_id
      t.integer :airport_id

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_air_pickup_drop_charges
  end
end
