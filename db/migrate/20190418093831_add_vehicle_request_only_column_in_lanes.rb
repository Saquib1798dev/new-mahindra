class AddVehicleRequestOnlyColumnInLanes < ActiveRecord::Migration
  def up
  	add_column :coordinate_pairs, :vehicle_request_only, :boolean, :default => false
  end

  def down
  	remove_column :coordinate_pairs, :vehicle_request_only
  end
end
