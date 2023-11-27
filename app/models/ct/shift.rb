class Ct::Shift < ActiveRecord::Base
  belongs_to :company
  has_one :calendar, as: :calendarable, dependent: :destroy
  has_many :supervisor_assignments, class_name: 'Ct::SupervisorAssignment', dependent: :destroy
  has_many :seat_assignments, class_name: 'Ct::SeatAssignment', dependent: :destroy
  has_many :rosterings, class_name: 'Ct::Rostering', dependent: :destroy
  has_many :operator_assignments, through: :rosterings, dependent: :destroy
  validates_presence_of :company_id, :name

  accepts_nested_attributes_for :calendar

  def start_and_end_enclosing(event_time)
    # if event_time is within this shift, return start & time this shift on
    # that day, otherwise return nil

    # try current day and previous day
    [event_time, event_time-1.day].each do |atime|
      if self.calendar.open_on_day_ignoring_exceptions?(atime)
        opening_time = self.calendar.opening_time_on_date(atime)
        closing_time = self.calendar.closing_time_on_date(atime)
        closing_time += 1.day if closing_time < opening_time
        return [opening_time, closing_time] if event_time.between?(opening_time, closing_time)
      end
    end

    return nil
  end

  def earliest_start_and_end(event_time)
    opening_time, closing_time = nil, nil
    begin
      opening_time, closing_time = start_and_end_enclosing(event_time)
      event_time += 30.minutes
    end while opening_time.blank?

    return [opening_time, closing_time]
  end

  def self.earliest_shift(shifts, event_time)
    return nil if shifts.blank?

    shifts.map { |shift|
      opening_time, closing_time = shift.earliest_start_and_end(event_time)
      [shift, opening_time, closing_time]
    }.sort { |a, b| a[1] <=> b[1] }.first
  end

  def self.in_order(company_id)
    Ct::Shift.where(active: true, company_id: company_id).
      map { |s| [s, s.earliest_start_and_end(Time.current)].flatten }.
      sort_by { |s| s[1] }
  end

  def self.in_order_new(company_id, date)
    Ct::Shift.where(active: true, company_id: company_id).
      map { |s| [s, s.earliest_start_and_end(date)].flatten }.
      sort_by { |s| s[1] }
  end

  def self.current_valid_shifts(company_id, time)
     Ct::Shift.where(active: true, company_id: company_id).
      map { |s| [s, s.earliest_start_and_end(time)].flatten }.
        select{ |shift, start_time, end_time| start_time <= time && end_time >= time}.compact
  end

  def deactivate!
    Ct::Shift.transaction do
      self.update_attribute(:active, false)
      Ct::SupervisorAssignment.where(shift_id: self.id).delete_all
      Ct::OperatorAssignment.where(shift_id: self.id).delete_all
    end
  end
end

# == Schema Information
#
# Table name: ct_shifts
#
#  id         :integer          not null, primary key
#  company_id :integer
#  name       :string(255)
#  created_at :datetime
#  updated_at :datetime
#  active     :boolean          default(TRUE)
#
# Indexes
#
#  index_ct_shifts_on_company_id  (company_id)
#
