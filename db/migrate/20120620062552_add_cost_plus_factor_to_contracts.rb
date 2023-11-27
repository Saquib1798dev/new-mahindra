class AddCostPlusFactorToContracts < ActiveRecord::Migration
  def self.up
    add_column     :contracts,  :cost_plus_percentage, :float, :default => 0
  end

  def self.down
    remove_column  :contracts,  :cost_plus_percentage
  end
end
