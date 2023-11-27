class AddLocations < ActiveRecord::Migration
  def self.up
    create_table :locations do |t|
      t.integer  :facility_id
      t.string   :name,          :limit => 255
      t.timestamps
    end
    add_column :facilities,         :track_inventory_by_location, :boolean
    add_column :inventories,        :inventory_reference,         :string,  :null => false, :default => ''
    add_column :inventory_audits,   :inventory_reference,         :string,  :null => false, :default => ''
    begin; remove_index :inventories, :name => :unique_inventory_index ; rescue; end;
    add_index :inventories, [:product_id, :owner_id, :facility_id, :location, :inventory_reference], :name => :unique_inventory_index, :unique => true
  end

  def self.down
    begin; remove_index :inventories, :name => :unique_inventory_index ; rescue; end;
    remove_column :inventory_audits,  :inventory_reference
    remove_column :inventories,       :inventory_reference
    remove_column :facilities,        :track_inventory_by_location
    drop_table    :locations
  end
end
