class AddUserstampsToAllTables < ActiveRecord::Migration
  def self.up
    add_column :companies, :creator_id, :integer
    add_column :companies, :updater_id, :integer

    add_column :company_relations, :creator_id, :integer
    add_column :company_relations, :updater_id, :integer

    add_column :consignment_contents, :creator_id, :integer
    add_column :consignment_contents, :updater_id, :integer

    add_column :consignment_items, :creator_id, :integer
    add_column :consignment_items, :updater_id, :integer

    add_column :consignments, :creator_id, :integer
    add_column :consignments, :updater_id, :integer

    add_column :drivers, :creator_id, :integer
    add_column :drivers, :updater_id, :integer

    add_column :events, :creator_id, :integer
    add_column :events, :updater_id, :integer

    add_column :lrs, :creator_id, :integer
    add_column :lrs, :updater_id, :integer

    add_column :pods, :creator_id, :integer
    add_column :pods, :updater_id, :integer

    add_column :received_consignment_contents, :creator_id, :integer
    add_column :received_consignment_contents, :updater_id, :integer

    add_column :routes, :creator_id, :integer
    add_column :routes, :updater_id, :integer

    add_column :trips, :creator_id, :integer
    add_column :trips, :updater_id, :integer

    add_column :vehicles, :creator_id, :integer
    add_column :vehicles, :updater_id, :integer
  end

  def self.down
    remove_column :companies, :creator_id
    remove_column :companies, :updater_id

    remove_column :company_relations, :creator_id
    remove_column :company_relations, :updater_id

    remove_column :consignment_contents, :creator_id
    remove_column :consignment_contents, :updater_id

    remove_column :consignment_items, :creator_id
    remove_column :consignment_items, :updater_id

    remove_column :consignments, :creator_id
    remove_column :consignments, :updater_id

    remove_column :drivers, :creator_id
    remove_column :drivers, :updater_id

    remove_column :events, :creator_id
    remove_column :events, :updater_id

    remove_column :lrs, :creator_id
    remove_column :lrs, :updater_id

    remove_column :pods, :creator_id
    remove_column :pods, :updater_id

    remove_column :received_consignment_contents, :creator_id
    remove_column :received_consignment_contents, :updater_id

    remove_column :routes, :creator_id
    remove_column :routes, :updater_id

    remove_column :trips, :creator_id
    remove_column :trips, :updater_id

    remove_column :vehicles, :creator_id
    remove_column :vehicles, :updater_id
  end
end
