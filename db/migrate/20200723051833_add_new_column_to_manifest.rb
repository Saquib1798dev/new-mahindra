class AddNewColumnToManifest < ActiveRecord::Migration
  def up 
    add_column :manifests, :parent_trip_id, :integer unless column_exists?(:manifests, :parent_trip_id)
  end

  def down
    remove_column :manifests, :parent_trip_id if column_exists?(:manifests, :parent_trip_id)
  end
end
