class AddingConsolidateAndDraftToTransportOrderExtenions < ActiveRecord::Migration
  def self.up
  	add_column :transport_order_extensions, :consolidate, :boolean, :default => false
  	add_column :transport_order_extensions, :draft, :boolean, :default => false
  end

  def self.down
  	remove_column :transport_order_extensions, :consolidate
  	remove_column :transport_order_extensions, :draft
  end
end