class AddLockVersionToInventory < ActiveRecord::Migration
  def self.up
    add_column :inventories, :lock_version, :integer, :default => 0
    add_index :inventories, [:product_id, :owner_id, :facility_id], :name => :unique_inventory_index, :unique => true
  end

  def self.down
    remove_index :inventories, :name => :unique_inventory_index
    remove_column :inventories, :lock_version
  end
end
