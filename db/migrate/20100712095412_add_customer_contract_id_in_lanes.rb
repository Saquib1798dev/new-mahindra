class AddCustomerContractIdInLanes < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :customer_contract_id, :integer
    add_column :coordinate_pairs, :creator_company_id,  :integer
  end

  def self.down
    remove_column :coordinate_pairs, :customer_contract_id
    remove_column :coordinate_pairs, :creator_company_id
  end
end
