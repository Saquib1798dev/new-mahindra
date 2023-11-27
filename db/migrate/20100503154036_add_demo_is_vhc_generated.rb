class AddDemoIsVhcGenerated < ActiveRecord::Migration
  def self.up
    add_column :manifests, :demo_is_vhc_generated, :boolean, :default => false
  end

  def self.down
    remove_column :manifests, :demo_is_vhc_generated
  end
end
