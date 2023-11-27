class PickupCalendar < ActiveRecord::Base
  has_one :calendar, as: :calendarable, dependent: :destroy
  belongs_to :facility
  belongs_to :provided_service_option
  belongs_to :delivery_calendar,  :class_name => 'Calendar',  :foreign_key => :delivery_calendar_id

  def build_calendar_with_defaults
    if facility.present? && provided_service_option_id.present?
      primary_facility = facility.company.try(:primary_facility)
      primary_cal = primary_facility.try(:pickup_calendar_for, provided_service_option_id).try(:calendar) if primary_facility.try(:id) != facility_id 
      build_calender_from(primary_cal)
    else
      self.build_calendar
    end
  end

  def build_calender_from(from_cal)
    return self.build_calendar if from_cal.blank?

    new_cal = self.build_calendar(from_cal.attributes.reject{ |k, v| ["calendarable_id", "calendarable_type", "created_at", "updated_at", "id"].include?(k) })
    from_cal.calendar_exceptions.each do |_excp|
      new_cal.calendar_exceptions.build(exception_type: _excp.exception_type, effective_on: _excp.effective_on, reason: _excp.reason)
    end
    new_cal
  end

  def pickup_calendar_configured?
    pickup_calendar_id.present? || calendar.present?
  end
    
  def delivery_calendar_configured?
    delivery_calendar_id.present?
  end

  def pickup_calendar
    Calendar.find_by_id(pickup_calendar_id) || calendar
  end
end

# == Schema Information
#
# Table name: pickup_calendars
#
#  id                         :integer          not null, primary key
#  facility_id                :integer
#  provided_service_option_id :integer
#  created_at                 :datetime
#  delivery_calendar_id       :integer
#  pickup_calendar_id         :integer
#  updated_at                 :datetime
#
# Indexes
#
#  idx_pickup_calendars_on_facility_pso  (facility_id,provided_service_option_id)
#
