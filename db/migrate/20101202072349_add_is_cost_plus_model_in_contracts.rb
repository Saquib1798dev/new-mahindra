class AddIsCostPlusModelInContracts < ActiveRecord::Migration
  def self.up
    add_column :contracts, :is_cost_plus_model, :boolean, :default => false
    add_column :contracts, :is_payment_passing_through, :boolean
  end

  def self.down
    remove_column :contracts, :is_cost_plus_model, :boolean
    remove_column :contracts, :is_payment_passing_through
  end
end
