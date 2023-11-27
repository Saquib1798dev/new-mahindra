class CreateManifestDepsPackages < ActiveRecord::Migration
  def change
    create_table :manifest_deps_packages do |t|
      t.integer  :manifest_id
      t.integer  :lr_id
      t.boolean  :is_manifest_package
      t.string   :package_label
      t.string   :deps_type
      t.timestamps
    end
  end
end
