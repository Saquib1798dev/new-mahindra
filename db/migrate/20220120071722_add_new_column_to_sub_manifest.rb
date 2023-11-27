class AddNewColumnToSubManifest < ActiveRecord::Migration
  def up
    add_column :sub_manifests, :marked_as_direct_delvery, :boolean  unless column_exists?(:sub_manifests, :marked_as_direct_delvery)
    add_column :sub_manifests, :original_exit_facility_id, :integer unless column_exists?(:sub_manifests, :original_exit_facility_id)
  end

  def down
    remove_column :sub_manifests, :marked_as_direct_delvery  if column_exists?(:sub_manifests, :marked_as_direct_delvery)
    remove_column :sub_manifests, :original_exit_facility_id if column_exists?(:sub_manifests, :original_exit_facility_id)
  end
end
