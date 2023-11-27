class AddRestrictConsignorOrConsigneeAsLrFacilityFlag < ActiveRecord::Migration
  def up
  	add_column :lane_planning_attributes, :consider_pickup_points_only_consignor, :boolean, default: true
  	add_column :lane_planning_attributes, :consider_drop_points_only_consignee, :boolean, default: true
  end

  def down
  	remove_column :lane_planning_attributes, :consider_pickup_points_only_consignor
  	remove_column :lane_planning_attributes, :consider_drop_points_only_consignee
  end
end
