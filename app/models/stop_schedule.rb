class StopSchedule < ActiveRecord::Base
  belongs_to :lane
  belongs_to :stop_sequence, foreign_key: :stop_id

  ORIGIN = 'origin'
  DESTINATION = 'destination'
  STOP = 'stop'

  validates_inclusion_of     :stop_type, in: [ORIGIN, DESTINATION, STOP]
  validates_format_of :arrival_time, :departure_time,
                    with: /\A\d{2}:\d{2}\z/,
                    allow_blank: true,
                    message: "must be in the format HH:MM"

  validates_presence_of      :departure_time, if: Proc.new { |s| s.stop_type == ORIGIN }, message: "^Origin departure time is required"
  validates_presence_of      :arrival_time, :departure_time, if: Proc.new { |s| s.stop_type == STOP }
  validates_presence_of      :arrival_time, if: Proc.new { |s| s.stop_type == DESTINATION }, message: "^Destination arrival time is required"
  validates_numericality_of  :arrival_day, only_integer: true, greater_than: 0, message: "^Day should be a number greater than 0" 
  validates_numericality_of  :dock_day, only_integer: true, greater_than: 0, message: "^Day should be a number greater than 0" 
  validates_numericality_of  :departure_day, only_integer: true, greater_than: 0, message: "^Day should be a number greater than 0" 
  validates_presence_of      :schedule_code, message: "^Schedule code is mandatory"
  validates_uniqueness_of    :schedule_code, scope: [:lane_id, :stop_id], if: Proc.new {|s| s.schedule_code_changed? }, message: "^Schedule Code should be uniq for lane"

  def scheduled_arrival_time(curr_date = nil)
    return nil if arrival_day.blank? || arrival_time.blank?
    date = curr_date.present? && curr_date.to_date || Date.current
    date = date + (arrival_day - 1).days
    date.beginning_of_day + Time.zone.parse(arrival_time)&.seconds_since_midnight.to_i.seconds
  end

  def scheduled_departure_time(curr_date = nil)
    return nil if departure_day.blank? || departure_time.blank?
    date = curr_date.present? && curr_date.to_date || Date.current
    date = date + (departure_day - 1).days
    date.beginning_of_day + Time.zone.parse(departure_time)&.seconds_since_midnight.to_i.seconds
  end

  def scheduled_docking_time(curr_date = nil)
    return nil if dock_day.blank? || docking_time.blank?
    date = curr_date.present? && curr_date.to_date || Date.current
    date = date + (dock_day - 1).days
    date.beginning_of_day + Time.zone.parse(docking_time)&.seconds_since_midnight.to_i.seconds
  end

end

# == Schema Information
#
# Table name: stop_schedules
#
#  id             :integer          not null, primary key
#  lane_id        :integer
#  stop_type      :string(16)
#  stop_id        :integer
#  arrival_time   :string(10)
#  departure_time :string(10)
#  departure_day  :integer          default(1)
#  created_at     :datetime
#  updated_at     :datetime
#  docking_time   :string(255)
#  tolerance_time :string(255)
#  schedule_code  :string(255)
#  arrival_day    :integer          default(1)
#  dock_day       :integer          default(1)
#
# Indexes
#
#  index_stop_schedules_on_lane_id  (lane_id)
#  index_stop_schedules_on_stop_id  (stop_id)
#
