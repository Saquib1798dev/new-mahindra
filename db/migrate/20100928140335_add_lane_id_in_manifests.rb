class AddLaneIdInManifests < ActiveRecord::Migration
  def self.up
    add_column :manifests, :lane_id, :integer
  end

  def self.down
    remove_column :manifests, :lane_id
  end
end
