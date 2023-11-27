class AddColumnSubManifestIdToEwayApiTable < ActiveRecord::Migration
  def up
    add_column :eway_apis, :sub_manifest_id, :integer unless column_exists?(:eway_apis, :sub_manifest_id)
  end

  def down
    remove_column :eway_apis, :sub_manifest_id if column_exists?(:eway_apis, :sub_manifest_id)
  end
end
