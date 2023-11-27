class EnhanceServiceProviderContracts < ActiveRecord::Migration
  def self.up
    change_table :service_provider_contracts do |t|
      t.column :air_import_contract_id, :integer
      t.column :air_export_contract_id, :integer
      t.column :sea_import_contract_id, :integer
      t.column :sea_export_contract_id, :integer
      t.column :road_partial_contract_id, :integer
      t.column :road_tl_contract_id, :integer
    end
  end

  def self.down
  end
end
