class ActivitySla < ActiveRecord::Base
  ACTIVITY = "activity"
  belongs_to :company
  belongs_to :facility
  
  validates_presence_of :activity, message: "^Activity is mandatory"
  validates_presence_of :cut_off_time, message: "^Cut off Time is mandatory"
  validate :validate_activity_times
  
  def trigger_activity_cut_off_time
    date  = Date.current
    date.beginning_of_day + Time.zone.parse(cut_off_time)&.seconds_since_midnight.to_i.seconds
  end

  def activity1_target_time
    date  = Date.current
    date = date + next_activity1_target_days.days
    date.beginning_of_day + Time.zone.parse(next_activity1_target_time)&.seconds_since_midnight.to_i.seconds
  end

  def activity2_target_time
    date  = Date.current
    date = date + next_activity2_target_days.days
    date.beginning_of_day + Time.zone.parse(next_activity2_target_time)&.seconds_since_midnight.to_i.seconds
  end

  def activity3_target_time
    date  = Date.current
    date = date + next_activity3_target_days.days
    date.beginning_of_day + Time.zone.parse(next_activity3_target_time)&.seconds_since_midnight.to_i.seconds
  end

  def validate_activity_times
    if (next_activity1.present? && next_activity2.present? &&(next_activity1 == next_activity2))  ||
       (next_activity1.present? && next_activity3.present? &&(next_activity1 ==  next_activity3)) ||
       (next_activity2.present? && next_activity3.present? &&(next_activity2 ==  next_activity3)) ||
       (activity.present? && next_activity1.present? && (activity == next_activity1)) ||
       (activity.present? && next_activity2.present? && (activity == next_activity2)) ||
       (activity.present? && next_activity3.present? && (activity == next_activity3))
      raise "Cannot add same activity more than one time"
    end
    raise "Cut off Time  #{cut_off_time} is invalid" if cut_off_time.present? && (cut_off_time =~ /^\d\d:\d\d$/).nil?
    raise "Next Activity-1 time #{next_activity1_target_time} is invalid" if next_activity1_target_time.present? && (next_activity1_target_time =~ /^\d\d:\d\d$/).nil?
    raise "Next Activity-2 time #{next_activity2_target_time} is invalid" if next_activity2_target_time.present? && (next_activity2_target_time =~ /^\d\d:\d\d$/).nil?
    raise "Next Activity-3 time #{next_activity3_target_time} is invalid" if next_activity3_target_time.present? && (next_activity3_target_time =~ /^\d\d:\d\d$/).nil?
    if next_activity1_target_days.present? && next_activity1_target_days > 3 || next_activity2_target_days.present? && next_activity2_target_days > 3 || next_activity3_target_days.present? && next_activity3_target_days > 3
      raise "Target days is invalid, allowed target days numeric value is 3 only "
    end

    [{"cut off time"=>cut_off_time},{"next activity1 time"=>next_activity1_target_time},{"next activity2 time"=>next_activity2_target_time},{"next activity3 time"=> next_activity3_target_time}].each do |hash|
      activity =  hash.keys.first
      activity_time = hash[activity]
      validate_target_time(activity,activity_time) if activity.present? && activity_time.present?
    end
    if next_activity1_target_time.blank? && next_activity1.blank? && next_activity1_target_days.blank? &&
       next_activity2_target_time.blank? && next_activity2.blank? && next_activity2_target_days.blank? &&
       next_activity3_target_time.blank? && next_activity3.blank? && next_activity3_target_days.blank?
       raise "Atleast one next activity is required"
    end
    if next_activity1_target_time.blank? || next_activity1.blank? || next_activity1_target_days.blank?
      error_message = "Activity-1 target time cannot not be blank" if next_activity1_target_time.blank?
      error_message = "Next Activity-1 cannot not be blank" if next_activity1.blank?
      error_message = "Activity-1 Target days cannot not be blank" if next_activity1_target_days.blank?
      error_message = '' if next_activity1_target_time.blank? && next_activity1.blank? && next_activity1_target_days.blank?
      raise error_message if error_message.present?

      if next_activity2_target_time.blank? || next_activity2.blank? || next_activity2_target_days.blank?
        error_message = "Activity-2 target time cannot not be blank" if next_activity2_target_time.blank?
        error_message = "Next Activity-2 cannot not be blank" if next_activity2.blank?
        error_message = "Activity-2 Target days cannot not be blank" if next_activity2_target_days.blank?
        error_message = '' if next_activity2_target_time.blank? && next_activity2.blank?  && next_activity2_target_days.blank?
        raise error_message if error_message.present?
        
        if next_activity3_target_time.blank? || next_activity3.blank? || next_activity3_target_days.blank?
          error_message = "Activity-3 target time cannot not be blank" if next_activity3_target_time.blank?
          error_message = "Next Activity-3 cannot not be blank" if next_activity3.blank?
          error_message = "Activity-3 Target days cannot not be blank" if next_activity3_target_days.blank?
          error_message = '' if next_activity3_target_time.blank? && next_activity3.blank? && next_activity3_target_days.blank?
          raise error_message if error_message.present?
        end
      end

    elsif next_activity2_target_time.blank? || next_activity2.blank? || next_activity2_target_days.blank?
      error_message = "Activity-2 target time cannot not be blank" if next_activity2_target_time.blank?
      error_message = "Next Activity-2 cannot not be blank" if next_activity2.blank?
      error_message = "Activity-2 Target days cannot not be blank" if next_activity2_target_days.blank?
      error_message = '' if next_activity2_target_time.blank? && next_activity2.blank?  && next_activity2_target_days.blank?
      raise error_message if error_message.present?

      if next_activity3_target_time.blank? || next_activity3.blank? || next_activity3_target_days.blank?
        error_message = "Activity-3 target time cannot not be blank" if next_activity3_target_time.blank?
        error_message = "Next Activity-3 cannot not be blank" if next_activity3.blank?
        error_message = "Activity-3 Target days cannot not be blank" if next_activity3_target_days.blank?
        error_message = '' if next_activity3_target_time.blank? && next_activity3.blank? && next_activity3_target_days.blank?
      end
      raise error_message if error_message.present?

    elsif next_activity3_target_time.blank? || next_activity3.blank? || next_activity3_target_days.blank?
      error_message = "Activity-3 target time cannot not be blank" if next_activity3_target_time.blank?
      error_message = "Next Activity-3 cannot not be blank" if next_activity3.blank?
      error_message = "Activity-3 Target days cannot not be blank" if next_activity3_target_days.blank?
      error_message = '' if next_activity3_target_time.blank? && next_activity3.blank? && next_activity3_target_days.blank?
      raise error_message if error_message.present?
    end

    if (cut_off_time.present? && next_activity1_target_time.present?) && (activity1_target_time < trigger_activity_cut_off_time )
      raise "Activity-1 time should be greater than trigger activity cut off time"
    elsif (next_activity2_target_time.present? && next_activity1_target_time.present?) && (activity2_target_time  <= activity1_target_time)
      raise "Activity-2 time should be greater than Activity-1 time"
    elsif (next_activity3_target_time.present? && next_activity2_target_time.present?) && (activity3_target_time  <= activity2_target_time)
      raise "Activity-3 time should be greater than Activity-2 time"
    elsif (next_activity3_target_time.present? && next_activity1_target_time.present?) && (activity3_target_time  <= activity1_target_time)
      raise "Activity-3 time should be greater than Activity-1 time"
    elsif (cut_off_time.present? && next_activity2_target_time.present?) && (activity2_target_time < trigger_activity_cut_off_time )
      raise "Activity-2 time should be greater than trigger activity cut off time"
    elsif (cut_off_time.present? && next_activity3_target_time.present?) && (activity3_target_time < trigger_activity_cut_off_time )
      raise "Activity-3 time should be greater than trigger activity cut off time"
    end 
  end

  def validate_target_time(attr_name, value)
    hours = value.split(':').first
    minutes = value.split(':').last
    raise "#{attr_name} #{value} is out of Range" unless hours.length == 2 && hours.to_i <= 23 && hours.to_i >= 0 && minutes.length == 2 &&  minutes.to_i <= 59 && minutes.to_i >= 0
  end

end

# == Schema Information
#
# Table name: activity_slas
#
#  id                         :integer          not null, primary key
#  company_id                 :integer
#  facility_id                :integer
#  activity                   :string(255)
#  cut_off_time               :string(255)
#  next_activity1             :string(255)
#  next_activity1_target_days :integer
#  next_activity1_target_time :string(255)
#  next_activity2             :string(255)
#  next_activity2_target_days :integer
#  next_activity2_target_time :string(255)
#  next_activity3             :string(255)
#  next_activity3_target_days :integer
#  next_activity3_target_time :string(255)
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#  creator_id                 :integer
#  updater_id                 :integer
#
