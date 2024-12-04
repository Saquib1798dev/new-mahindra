class WaypointMapping < ActiveRecord::Base
  belongs_to                    :waypoint
  belongs_to                    :coordinate_pair
  belongs_to                    :city_pair, foreign_key: 'coordinate_pair_id'
  validates_presence_of         :waypoint_id, :coordinate_pair_id, :sequence, :hours_from_origin, :minutes_from_origin
  validates_numericality_of     :hours_from_origin, greater_than_or_equal_to: 0
  validates_numericality_of     :minutes_from_origin, greater_than_or_equal_to: 0, less_than: 60
  validates_uniqueness_of       :waypoint_id, :scope => [:coordinate_pair_id], :message => '^Waypoint already added for city pair'

  delegate                      :display_name, :coordinate, :set_coordinate, :geo_fence_radius, :city, :state, to: :waypoint, allow_nil: true
  after_save                    :reindex_city_pair

  attr_accessor    :waypoint_name

  scope :sequential, -> { order(:sequence) }

  def name
    waypoint.try(:name)
  end

  def eta(origin_time=nil)
    origin_time.present? ? origin_time + time_from_origin : nil
  end

  def time_from_origin
    hours_from_origin.to_f.hours + minutes_from_origin.to_f.minutes
  end

  def display_hours_from_origin
    hours_from_origin.to_s.rjust(2, padstr='0')
  end

  def display_minutes_from_origin
    minutes_from_origin.to_s.rjust(2, padstr='0')
  end

  def reindex_city_pair
    coordinate_pair.try(:send, :xapian_mark_needs_index) if coordinate_pair.respond_to?(:xapian_mark_needs_index)
  end

end

# == Schema Information
#
# Table name: waypoint_mappings
#
#  id                  :integer          not null, primary key
#  coordinate_pair_id  :integer
#  waypoint_id         :integer
#  sequence            :integer
#  hours_from_origin   :integer
#  minutes_from_origin :integer
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#
