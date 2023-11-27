class DropServiceProviderContractLanes < ActiveRecord::Migration
  def self.up
    drop_table :service_provider_contract_lanes
  end

  def self.down
  end
end
