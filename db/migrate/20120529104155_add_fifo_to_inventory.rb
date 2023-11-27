class AddFifoToInventory < ActiveRecord::Migration
  def self.up
    add_column :inventories,      :fifo_no, :string, :limit => 12
    add_column :inventory_audits, :fifo_no, :string, :limit => 12
    add_column :lr_pick_details,  :fifo_no, :string, :limit => 12
  end

  def self.down
    remove_column :inventories,      :fifo_no
    remove_column :inventory_audits, :fifo_no
    remove_column :lr_pick_details,  :fifo_no
  end
end
