class AddDispatchDateToManifestLr < ActiveRecord::Migration
  def up
    add_column :manifest_lrs, :dispatched_at, :datetime unless column_exists?(:manifest_lrs, :dispatched_at)
  end
  def down
    remove_column :manifest_lrs, :dispatched_at if column_exists?(:manifest_lrs, :dispatched_at)
  end
end
