class AddMediatorId < ActiveRecord::Migration
  def self.up
    add_column :company_relationships, :is_vendor_an_intermediary, :boolean, :default => false
    add_column :requests, :mediator_id, :integer
    add_column :responses, :mediator_id, :integer
    add_column :transport_orders, :mediator_id, :integer
  end

  def self.down
    remove_column :transport_orders, :mediator_id
    remove_column :responses, :mediator_id
    remove_column :requests, :mediator_id
    remove_column :company_relationships, :is_vendor_an_intermediary
  end
end
