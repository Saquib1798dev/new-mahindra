class CreateSubManifestTable < ActiveRecord::Migration
  def up
    create_table :sub_manifests do |t|
      t.integer      :manifest_id
      t.integer      :number
      t.integer      :entry_facility_id
      t.integer      :exit_facility_id
      t.integer      :creator_id
      t.integer      :updater_id
      t.timestamps
    end
    add_index :sub_manifests, [:manifest_id, :number], unique: true
    add_column  :manifest_lrs, :sub_manifest_id, :integer
    mlrs = ManifestLr.where('sub_manifest_number is not null').select('distinct manifest_id, sub_manifest_number, exit_facility_id, entry_facility_id').all
    mlrs.map do |mlr| 
      attrs = mlr.attributes.clone
      attrs["number"] = attrs.delete("sub_manifest_number")
      SubManifest.create!(attrs) 
    end
    mlrs = ManifestLr.where('sub_manifest_number is not null').all
    mlrs.map do |mlr|
      mlr.sub_manifest_id = SubManifest.where(manifest_id: mlr.manifest_id, number: mlr.sub_manifest_number).first.try(:id)
      mlr.save!
    end
    remove_column :manifest_lrs, :sub_manifest_number, :entry_facility_id, :exit_facility_id
  end

  def down
    add_column :manifest_lrs, :sub_manifest_number, :integer
    add_column :manifest_lrs, :entry_facility_id, :integer
    add_column :manifest_lrs, :exit_facility_id, :integer
    mlrs = ManifestLr.where('sub_manifest_id is not null').includes(:sub_manifest)
    mlrs.map do |mlr|
      sub = mlr.sub_manifest
      mlr.sub_manifest_number = sub.number
      mlr.entry_facility_id = sub.entry_facility_id
      mlr.exit_facility_id = sub.exit_facility_id
      mlr.save!
    end
    remove_column :manifest_lrs, :sub_manifest_id
    drop_table :sub_manifests
  end
end
