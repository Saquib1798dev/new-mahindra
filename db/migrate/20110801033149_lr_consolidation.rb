class LrConsolidation < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :parent_lr_id, :integer
  end

  def self.down
    remove_column :transport_orders, :parent_lr_id
  end
end
