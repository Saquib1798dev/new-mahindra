class AddLoadedAttrsToManifestLrs < ActiveRecord::Migration
  def change
    add_column  :manifest_lrs, :loaded_by_id, :integer
  end
end
