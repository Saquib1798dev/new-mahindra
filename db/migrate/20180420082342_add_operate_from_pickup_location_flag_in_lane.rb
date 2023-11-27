class AddOperateFromPickupLocationFlagInLane < ActiveRecord::Migration
  def self.up
  	add_column :coordinate_pairs, :operate_from_pickup_location, :boolean, default: true
  end

  def self.down
  	remove_column :coordinate_pairs, :operate_from_pickup_location
  end
end
