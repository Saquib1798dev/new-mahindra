class CreateManifestLrs < ActiveRecord::Migration
  def self.up
    create_table :manifest_lrs do |t|
      t.integer  :manifest_id
      t.integer  :lr_id
      t.string   :status,                 :limit => 15
      t.string   :loaded_at_location,     :limit => 50
      t.string   :unloaded_at_location,   :limit => 50
      t.integer  :loaded_at_facility_id
      t.integer  :unloaded_at_facility_id
      t.datetime :loaded_at
      t.datetime :unloaded_at
      t.timestamps
    end
  end

  def self.down
    drop_table :manifest_lrs
  end
end
