class AddTripInfoToManifestLr < ActiveRecord::Migration
  def change
    add_column :manifest_lrs, :sub_manifest_number, :integer
    add_column :manifest_lrs, :entry_facility_id, :integer
    add_column :manifest_lrs, :exit_facility_id, :integer
  end
end
