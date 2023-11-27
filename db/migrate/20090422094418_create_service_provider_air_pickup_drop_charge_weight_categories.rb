class CreateServiceProviderAirPickupDropChargeWeightCategories < ActiveRecord::Migration
  def self.up
    create_table :service_provider_air_pickup_drop_charge_weight_categories do |t|
      t.integer :service_provider_air_pickup_drop_charge_id
      t.float :minimum_weight
      t.float :per_kg_charge
      t.float :mimimum_charge
      t.float :additional_charge
      t.float :high_value_additional_charge

      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_air_pickup_drop_charge_weight_categories
  end
end
