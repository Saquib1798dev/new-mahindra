class RemoveUnusedTables < ActiveRecord::Migration
  def self.up
    drop_table :ocean_bill_of_ladings
    drop_table :consignment_items
  end

  def self.down
  end
end
