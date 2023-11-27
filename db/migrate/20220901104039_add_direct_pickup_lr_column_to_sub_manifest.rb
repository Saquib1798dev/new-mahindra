class AddDirectPickupLrColumnToSubManifest < ActiveRecord::Migration
  def up
    add_column :sub_manifests, :is_direct_pickup, :boolean  unless column_exists?(:sub_manifests, :is_direct_pickup)
  end

  def down
    remove_column :sub_manifests, :is_direct_pickup  if column_exists?(:sub_manifests, :is_direct_pickup)
  end
end
