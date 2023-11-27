class AddManifestDateInManifests < ActiveRecord::Migration
  def self.up
    add_column :manifests, :manifest_date, :datetime
  end

  def self.down
    remove_column :manifests, :manifest_date
  end
end
