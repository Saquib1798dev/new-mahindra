class AddDeviceTokensToManifests < ActiveRecord::Migration
  def up
    add_column :manifests, :device_tokens, :string, :limit => 2048, default: "--- []\n" unless column_exists?(:manifests, :device_tokens)
  end

  def self.down
    remove_column :manifests, :device_tokens 
  end
end
