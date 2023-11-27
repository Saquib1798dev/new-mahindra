class RenameContractIdInServiceProviderContractLane < ActiveRecord::Migration
  def self.up
    rename_column :service_provider_contract_lanes, :contract_id, :service_provider_contract_id
  end

  def self.down
    rename_column :service_provider_contract_lanes, :service_provider_contract_id, :contract_id
  end
end
