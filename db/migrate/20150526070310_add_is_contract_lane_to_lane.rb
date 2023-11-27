class AddIsContractLaneToLane < ActiveRecord::Migration
  def up
    add_column :coordinate_pairs, :is_contract_lane, :boolean
    add_column :coordinate_pairs, :is_pickup_lane, :boolean
    add_column :coordinate_pairs, :is_delivery_lane, :boolean

    RatingRule.includes(lane_service: [:lane]).map(&:lane).uniq.each do |lane|
      next if lane.customer_contract_id.present?
      lane.is_contract_lane = true
      lane.save! if lane.valid?
    end
    Lane.includes(:lane_addnl_attrs).all.each do |lane|
	    if lane.destination.is_a?(Facility) && lane.destination.company.is_a?(ServiceProvider) && 
        lane.destination_region_radius_value > DEFAULT_REGION_RADIUS
        lane.is_delivery_lane = true
      end
      lane.is_contract_lane = false if lane.is_contract_lane.blank?
      lane.is_delivery_lane = false if lane.is_delivery_lane.blank?
      lane.is_pickup_lane = false if lane.is_pickup_lane.blank?
      lane.save! if lane.valid?
    end
  end

  def down
    remove_column :coordinate_pairs, :is_contract_lane
    remove_column :coordinate_pairs, :is_pickup_lane
    remove_column :coordinate_pairs, :is_delivery_lane
  end
end
