class ChangesToServiceProviderContractTables < ActiveRecord::Migration
  def self.up
    drop_table :service_provider_contracts
    add_column :service_provider_air_contracts, :service_provider_id, :integer
  end

  def self.down
  end
end
