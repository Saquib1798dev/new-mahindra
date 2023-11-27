class AddColumnCreatorUpdaterInContractTable < ActiveRecord::Migration
  def self.up
  	add_column :contracts, :creator_id, :integer
  	add_column :contracts, :updater_id, :integer
  	add_column :default_holds, :creator_id, :integer
  	add_column :default_holds, :updater_id, :integer
  end

  def self.down
  	remove_column :contracts, :creator_id
  	remove_column :contracts, :updater_id
  	remove_column :default_holds, :creator_id
  	remove_column :default_holds, :updater_id
  end
end
