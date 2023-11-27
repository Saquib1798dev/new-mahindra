class CreateManifestPackages < ActiveRecord::Migration
  def change
    create_table :manifest_packages do |t|
      t.string :label
      t.integer :manifest_lr_id
      t.datetime :loaded_at
      t.integer :loader_id
      t.integer :loading_facility_id
      t.datetime :unloaded_at
      t.integer :unloader_id
      t.integer :unloading_facility_id

      t.timestamps
    end
  end
end
