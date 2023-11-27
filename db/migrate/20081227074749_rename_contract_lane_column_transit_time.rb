class RenameContractLaneColumnTransitTime < ActiveRecord::Migration
  def self.up
    rename_column :contract_lanes, :trasit_time, :transit_time
  end

  def self.down
    rename_column :contract_lanes, :transit_time, :trasit_time
  end
end
