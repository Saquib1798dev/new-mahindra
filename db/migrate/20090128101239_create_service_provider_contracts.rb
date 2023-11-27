class CreateServiceProviderContracts < ActiveRecord::Migration
  def self.up
    create_table :service_provider_contracts do |t|
      t.integer :service_provider_id
      t.datetime :validity_starts_at
      t.datetime :validity_ends_at

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_contracts
  end
end
