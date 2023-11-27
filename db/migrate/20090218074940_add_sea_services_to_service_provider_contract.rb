class AddSeaServicesToServiceProviderContract < ActiveRecord::Migration
  def self.up
    add_column :service_provider_contracts, :sea_export_lcl_contract_id, :integer
    add_column :service_provider_contracts, :sea_export_cl_contract_id, :integer
    add_column :service_provider_contracts, :sea_import_lcl_contract_id, :integer
    add_column :service_provider_contracts, :sea_import_cl_contract_id, :integer
    remove_column :service_provider_contracts, :sea_import_contract_id
    remove_column :service_provider_contracts, :sea_export_contract_id
  end

  def self.down
    remove_column :service_provider_contracts, :sea_export_lcl_contract_id
    remove_column :service_provider_contracts, :sea_export_cl_contract_id
    remove_column :service_provider_contracts, :sea_import_lcl_contract_id
    remove_column :service_provider_contracts, :sea_import_cl_contract_id
    add_column :service_provider_contracts, :sea_import_contract_id, :integer
    add_column :service_provider_contracts, :sea_export_contract_id, :integer
  end
end
