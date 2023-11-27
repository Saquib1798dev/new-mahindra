class CreateServiceProviderAirAdditionalCharges < ActiveRecord::Migration
  def self.up
    create_table :service_provider_air_additional_charges do |t|
      t.integer :service_provider_air_additional_charge_contract_id
      t.string :description
      t.text   :rule

      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_air_additional_charges
  end
end
