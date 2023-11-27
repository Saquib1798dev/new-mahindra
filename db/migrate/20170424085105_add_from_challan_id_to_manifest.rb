class AddFromChallanIdToManifest < ActiveRecord::Migration
  def up
  	add_column :manifests, :from_challan_id, :integer
  end

  def down
  	remove_column :manifests, :from_challan_id
  end
end
