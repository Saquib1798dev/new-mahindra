class RenamePeriodToContractsAndAddAddionalColumns < ActiveRecord::Migration
  def self.up
    rename_table :periods, :contracts
    add_column   :contracts, :vendor_id,   :integer
    add_column   :contracts, :customer_id, :integer
    Contract.transaction do
      return_statuses = Contract.all.map do |c|
        service_provider_id = c.provided_service_option.provided_service.service_provider_id
        c.update_attributes!(:vendor_id => :service_provider_id)
      end
    end
    rename_column :rating_rules, :period_id, :contract_id
  end

  def self.down
    rename_column :rating_rules,  :contract_id, :period_id
    remove_column :contracts,     :customer_id
    remove_column :contracts,     :vendor_id
    rename_table  :contracts,     :periods
  end
end
