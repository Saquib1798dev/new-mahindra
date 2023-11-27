class CreateVehicleUtilization < ActiveRecord::Migration
  def up
  	create_table :vehicle_utilizations do |t|
  	  t.integer  :challan_id
  	  t.integer  :lane_id
  	  t.decimal  :weight_capacity, :precision => 12, :scale => 3
  	  t.decimal  :weight_utilized, :precision => 12, :scale => 3
  	  t.decimal  :volume_capacity, :precision => 12, :scale => 3
  	  t.decimal  :volume_utilized, :precision => 12, :scale => 3
  	  t.timestamps
  	end
  end

  def down
  	drop_table :vehicle_utilizations
  end
end
