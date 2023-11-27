class AddChargeTypeColumnToContractLane < ActiveRecord::Migration
  def self.up
    add_column :contract_lanes, :charge_type, :string
  end

  def self.down
    remove_column :contract_lanes, :charge_type
  end
end
