class CreateManifestLrDepsImages < ActiveRecord::Migration
  def change
    create_table :manifest_lr_deps_images do |t|
      t.integer  :manifest_id
      t.integer  :lr_id
      t.string   :deps_type
      t.timestamps
    end
  end
end
