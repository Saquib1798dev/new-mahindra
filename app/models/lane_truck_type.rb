class LaneTruckType < ActiveRecord::Base
   belongs_to :lane_service
   belongs_to :truck_type
   belongs_to :truck_category

   validates_presence_of :truck_category_id

  attr_accessor :is_subscribed, :is_new_record
end
# == Schema Information
#
# Table name: lane_truck_types
#
#  id                :integer          not null, primary key
#  lane_service_id   :integer
#  truck_category_id :integer
#  transit_days      :integer
#  transit_hours     :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  creator_id        :integer
#  updater_id        :integer
#

#  transit_hours             :integer
