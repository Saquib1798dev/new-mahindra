class VehicleUtilization < ActiveRecord::Base

	belongs_to      :challan
	belongs_to 			:lane

	def weight_utilized_percentage
		find_percentage_by(weight_utilized, weight_capacity)
	end

	def volume_utilized_percentage
		find_percentage_by(volume_utilized, volume_capacity)
	end

	def chargable_weight_utilized_percentage
		find_percentage_by(chargable_weight_utilized, weight_capacity)
	end

private

	def find_percentage_by(utilized, capacity)
		return "0.0 %" if capacity.blank? || capacity.zero?
		"#{((utilized.to_f / capacity) * 100.0).to_f.round(2)} %"
	end
	
end

# == Schema Information
#
# Table name: vehicle_utilizations
#
#  id                        :integer          not null, primary key
#  challan_id                :integer
#  lane_id                   :integer
#  weight_capacity           :decimal(12, 3)
#  weight_utilized           :decimal(12, 3)
#  volume_capacity           :decimal(12, 3)
#  volume_utilized           :decimal(12, 3)
#  created_at                :datetime
#  updated_at                :datetime
#  chargable_weight_utilized :decimal(12, 3)
#
