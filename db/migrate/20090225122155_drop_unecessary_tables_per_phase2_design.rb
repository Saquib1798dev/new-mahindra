class DropUnecessaryTablesPerPhase2Design < ActiveRecord::Migration
  def self.up
    drop_table :consignments
    drop_table :contract_lanes
    drop_table :contracts
    drop_table :deliveries
    drop_table :drivers
    drop_table :events
    drop_table :in_transit_updates
    drop_table :invoice_lr_charge_items
    drop_table :invoice_lr_items
    drop_table :invoices
    drop_table :lrs
    drop_table :pickups
    drop_table :pods
    drop_table :received_consignment_contents
    drop_table :routes
    drop_table :trips
    drop_table :ttexceptions
    drop_table :vehicles
    remove_column :consignment_contents, :consignment_id
    remove_column :consignment_items, :consignment_id
  end

  def self.down
  end
end
