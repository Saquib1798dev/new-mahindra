class AddContractIdColumnToContractLane < ActiveRecord::Migration
  def self.up
    add_column :contract_lanes, :contract_id, :integer
  end

  def self.down
    remove_column :contract_lanes, :contract_id
  end
end
