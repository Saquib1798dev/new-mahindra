class ValidatyDatesInServiceProviderContract < ActiveRecord::Migration
  def self.up
    remove_column :service_provider_contracts, :validity_starts_at
    remove_column :service_provider_contracts, :validity_ends_at
    add_column :service_provider_air_contracts, :validity_starts_at, :datetime
    add_column :service_provider_air_contracts, :validity_ends_at, :datetime
  end

  def self.down
    add_column :service_provider_contracts, :validity_starts_at, :datetime
    add_column :service_provider_contracts, :validity_ends_at, :datetime
    remove_column :service_provider_air_contracts, :validity_starts_at
    remove_column :service_provider_air_contracts, :validity_ends_at
  end
end
