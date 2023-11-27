class AddLaneDeliveryByPackageScan < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :delivery_by_package_scan, :boolean, default: false
  end

  def down
  	remove_column :coordinate_pairs, :delivery_by_package_scan
  end
end
