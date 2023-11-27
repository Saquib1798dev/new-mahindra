class AddIndexToProvisionDetails < ActiveRecord::Migration
  def self.up
    add_index :provision_details, :contract_id
    add_index :provision_details, :facility_id
  end

  def self.down
    remove_index :provision_details, :contract_id
    remove_index :provision_details, :facility_id
  end
end
