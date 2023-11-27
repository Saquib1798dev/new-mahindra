class AddLocationToInventories < ActiveRecord::Migration
  def self.up
    add_column :inventories,      :location, :string, :limit => 255
    add_column :inventory_audits, :location, :string, :limit => 255
    begin; remove_index :inventories, :name => :unique_inventory_index ; rescue; end;
    add_index :inventories, [:product_id, :owner_id, :facility_id, :location], :name => :unique_inventory_index, :unique => true
    Inventory.all.each { |i| i.location = Inventory::SYSTEM_LOCATION; i.save! }
    InventoryAudit.all.each { |ia| ia.location = Inventory::SYSTEM_LOCATION; ia.save! }
  end

  def self.down
    begin; remove_index :inventories, :name => :unique_inventory_index ; rescue; end;
    add_index :inventories, [:product_id, :owner_id, :facility_id], :name => :unique_inventory_index, :unique => true
    remove_column :inventories,      :location
    remove_column :inventory_audits, :location
  end
end
