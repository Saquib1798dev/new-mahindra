class ManifestLrPurpose < ActiveRecord::Migration
  def up
    add_column :manifest_lrs, :purpose, :string, limit: 5 unless column_exists?(:manifest_lrs, :purpose)
  end

  def down
    remove_column :manifest_lrs, :purpose if column_exists?(:manifest_lrs, :purpose)
  end
end
