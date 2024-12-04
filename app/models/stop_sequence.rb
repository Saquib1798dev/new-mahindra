class StopSequence < ActiveRecord::Base
  # stampable
  belongs_to            :static_route
  belongs_to            :facility
  has_one				        :lane, through: :static_route
  has_many              :stop_schedules, foreign_key: :stop_id
  acts_as_list          :scope => :static_route_id, :column => 'position'
  #validates_presence_of :static_route_id, :facility_id
  validates_presence_of :facility_id
  after_destroy         :update_enroute_type
  after_create          :update_enroute_type
  
  attr_accessor         :facility_name

  audited associated_with: :lane, allow_mass_assignment: true

  DEFAULT = 'DEFAULT'

  def update_enroute_type
    lane.enroute_location_type = (self.lane.stop_sequences.count == 0) ? Lane::NO_ENROUTE_LOCATION : Lane::SPECIFIC_ENROUTE_LOCATIONS
    #lane.update_attributes(enroute_location_type: enroute_data)
    lane.save! if lane.changed?
  end

  def stop_schedule(code=DEFAULT)
    stop_schedules.detect{|sc| sc.schedule_code == code}
  end

end

# == Schema Information
#
# Table name: stop_sequences
#
#  id               :integer          not null, primary key
#  static_route_id  :integer
#  facility_id      :integer
#  position         :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime
#  updated_at       :datetime
#  is_pickup_point  :boolean          default(TRUE)
#  is_drop_point    :boolean          default(TRUE)
#  is_transit_point :boolean
#
# Indexes
#
#  index_stop_sequences_on_static_route_id  (static_route_id)
#
