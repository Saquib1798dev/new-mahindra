class AddUserstampsToManifestLrs < ActiveRecord::Migration
  def self.up
    add_column :manifest_lrs, :creator_id, :integer
    add_column :manifest_lrs, :updater_id, :integer
  end

  def self.down
    remove_column :manifest_lrs, :creator_id
    remove_column :manifest_lrs, :updater_id
  end
end
