class CreateServiceProviderContractLanes < ActiveRecord::Migration
  def self.up
    create_table :service_provider_contract_lanes do |t|
      t.integer :contract_id
      t.string :lane_priority
      t.string :origin_city
      t.string :destination_city
      t.string :mode
      t.float :rate_per_kg_km

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_contract_lanes
  end
end
