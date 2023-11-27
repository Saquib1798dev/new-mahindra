class AddIndexOnMediatorId < ActiveRecord::Migration
  def self.up
    add_index :responses,        :mediator_id
    add_index :transport_orders, :mediator_id
  end

  def self.down
    remove_index :transport_orders, :mediator_id
    remove_index :responses,        :mediator_id
  end
end
