class AddLrPickDetails < ActiveRecord::Migration
  def self.up
    create_table :lr_pick_details do |t|
      t.integer  :lr_content_id,       :null => false
      t.string   :location,            :limit => 255
      t.string   :inventory_reference, :null => false, :default => ''
      t.integer  :units
      t.userstamps
      t.timestamps
    end
    add_column    :lr_contents, :inventory_reference, :string, :null => false, :default => ''
    change_column :inventories, :product_id, :integer
    change_column :inventory_audits, :product_id, :integer
    begin; remove_index :lr_pick_details, :name => :unique_lr_pick_detail_index ; rescue; end;
    add_index :lr_pick_details, [:lr_content_id, :location, :inventory_reference], :name => :unique_lr_pick_detail_index, :unique => true
  end

  def self.down
    begin; remove_index :lr_pick_details, :name => :unique_lr_pick_detail_index ; rescue; end;
    remove_column  :lr_contents, :inventory_reference
    change_column  :inventories, :product_id, :string
    change_column  :inventory_audits, :product_id, :string
    drop_table :lr_pick_details
  end
end
