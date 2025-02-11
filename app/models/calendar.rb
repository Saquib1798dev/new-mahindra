class Calendar < ActiveRecord::Base
  belongs_to :calendarable, polymorphic: true
  belongs_to :company
  has_many :calendar_exceptions

  validates_format_of :monday_opens_at, :monday_closes_at,
  :tuesday_opens_at, :tuesday_closes_at,
  :wednesday_opens_at, :wednesday_closes_at,
  :thursday_opens_at, :thursday_closes_at,
  :friday_opens_at, :friday_closes_at,
  :saturday_opens_at, :saturday_closes_at,
  :sunday_opens_at, :sunday_closes_at,
  with: /\A\d{2}:\d{2}\z/,
  allow_blank: true,
  message: "must be in the format HH:MM"

  validates_presence_of :monday_opens_at, :monday_closes_at, if: Proc.new { |c| c.monday_is_working? }
  validates_presence_of :tuesday_opens_at, :tuesday_closes_at, if: Proc.new { |c| c.tuesday_is_working? }
  validates_presence_of :wednesday_opens_at, :wednesday_closes_at, if: Proc.new { |c| c.wednesday_is_working? }
  validates_presence_of :thursday_opens_at, :thursday_closes_at, if: Proc.new { |c| c.thursday_is_working? }
  validates_presence_of :friday_opens_at, :friday_closes_at, if: Proc.new { |c| c.friday_is_working? }
  validates_presence_of :saturday_opens_at, :saturday_closes_at, if: Proc.new { |c| c.saturday_is_working? }
  validates_presence_of :sunday_opens_at, :sunday_closes_at, if: Proc.new { |c| c.sunday_is_working? }
  validates_uniqueness_of   :name, :scope => [:company_id], if: Proc.new { |c| c.company_id.present? }
  validate :validate_time_format

  accepts_nested_attributes_for :calendar_exceptions, reject_if: lambda { |exp| exp[:effective_on].blank? }, allow_destroy: true

  def opening_time_on_date(atime)
    atime = atime.in_time_zone
    Time.zone.parse("#{atime.strftime('%Y-%m-%d')} #{regular_opening_time(atime)}")
  end

  def closing_time_on_date(atime)
    atime = atime.in_time_zone
    Time.zone.parse("#{atime.strftime('%Y-%m-%d')} #{regular_closing_time(atime)}")
  end

  def regular_opening_time(atime)
    atime = atime.in_time_zone
    open_time = self.send [:sunday_opens_at, :monday_opens_at, :tuesday_opens_at, :wednesday_opens_at, :thursday_opens_at, :friday_opens_at, :saturday_opens_at][atime.wday]
    open_time.present? ? open_time : [sunday_opens_at, monday_opens_at, tuesday_opens_at, wednesday_opens_at, thursday_opens_at, friday_opens_at, saturday_opens_at].reject(&:blank?).first
  end

  def regular_closing_time(atime)
    atime = atime.in_time_zone
    close_time = self.send [:sunday_closes_at, :monday_closes_at, :tuesday_closes_at, :wednesday_closes_at, :thursday_closes_at, :friday_closes_at, :saturday_closes_at][atime.wday]
    close_time.present? ? close_time : [sunday_closes_at, monday_closes_at, tuesday_closes_at, wednesday_closes_at, thursday_closes_at, friday_closes_at, saturday_closes_at].reject(&:blank?).first
  end

  def within_regular_working_hours?(atime)
    atime = atime.in_time_zone
    opening_time = regular_opening_time(atime)
    closing_time = regular_closing_time(atime)
    opening_time <= atime.strftime("%H:%M") && atime.strftime("%H:%M") <= closing_time
  end

  def before_opening_time?(atime)
    atime = atime.in_time_zone
    opening_time = regular_opening_time(atime)
    atime.strftime("%H:%M") < opening_time
  end

  def open_on_day?(atime)
    atime = atime.in_time_zone
    regularly_open = self.send [:sunday_is_working, :monday_is_working, :tuesday_is_working, :wednesday_is_working, :thursday_is_working, :friday_is_working, :saturday_is_working][atime.wday]
    regularly_open && calendar_exceptions.exceptionally_closed.on_date(atime).blank? || !regularly_open && calendar_exceptions.exceptionally_open.on_date(atime).present?
  end

  def open_on_day_ignoring_exceptions?(atime)
    atime = atime.in_time_zone
    self.send [:sunday_is_working, :monday_is_working, :tuesday_is_working, :wednesday_is_working, :thursday_is_working, :friday_is_working, :saturday_is_working][atime.wday]
  end

  def not_working?
    !monday_is_working && !tuesday_is_working && !wednesday_is_working && !thursday_is_working && !friday_is_working && !saturday_is_working && !sunday_is_working
  end

  def to_s
    desc = []
    [:monday, :tuesday, :wednesday, :thursday, :friday, :saturday, :sunday].each { |day|
      desc << "#{day.to_s[0..2].capitalize} #{self.send(day.to_s + '_opens_at')}-#{self.send(day.to_s + '_closes_at')}" if self.send(day.to_s + "_is_working")
    }
    desc.join(', ')
  end

  def get_extra_worked_hours_between(atime, btime)
    atime, btime, total_seconds = atime.in_time_zone, btime.in_time_zone, 0.0
    total_seconds += opening_time_on_date(atime) > atime ? ([opening_time_on_date(atime), btime].min - atime) : 0.0
    total_seconds += closing_time_on_date(btime) < btime ? (btime - [closing_time_on_date(btime), atime].max) : 0.0
    (total_seconds / 3600.0).round(2)
  end

  def last_n_working_days(n)
    w_day_arr = []
    count = 0
    until w_day_arr.size >= n
      count += 1
      d = Date.today - count.day
      w_day_arr.prepend(d) if open_on_day?(d.to_time)
    end
    w_day_arr
  end

  private

  def validate_time_format
    [:monday, :tuesday, :wednesday, :thursday, :friday, :saturday, :sunday].each do |day|
      [:_opens_at, :_closes_at].each do |_action|
        _h_and_m = self.send(day.to_s + _action.to_s).to_s
        errors.add((day.to_s + _action.to_s).to_sym, "Invalid 24 hour's Format") if _h_and_m.present? && _h_and_m != _h_and_m.match("([01]?[0-9]|2[0-3]):[0-5][0-9]").try(:[], 0)
      end
    end
  end
end

# == Schema Information
#
# Table name: calendars
#
#  id                   :integer          not null, primary key
#  monday_is_working    :boolean          default(TRUE)
#  monday_opens_at      :string(5)        default("09:00")
#  monday_closes_at     :string(5)        default("18:00")
#  tuesday_is_working   :boolean          default(TRUE)
#  tuesday_opens_at     :string(5)        default("09:00")
#  tuesday_closes_at    :string(5)        default("18:00")
#  wednesday_is_working :boolean          default(TRUE)
#  wednesday_opens_at   :string(5)        default("09:00")
#  wednesday_closes_at  :string(5)        default("18:00")
#  thursday_is_working  :boolean          default(TRUE)
#  thursday_opens_at    :string(5)        default("09:00")
#  thursday_closes_at   :string(5)        default("18:00")
#  friday_is_working    :boolean          default(TRUE)
#  friday_opens_at      :string(5)        default("09:00")
#  friday_closes_at     :string(5)        default("18:00")
#  saturday_is_working  :boolean          default(FALSE)
#  saturday_opens_at    :string(5)        default("")
#  saturday_closes_at   :string(5)        default("")
#  sunday_is_working    :boolean          default(FALSE)
#  sunday_opens_at      :string(5)        default("")
#  sunday_closes_at     :string(5)        default("")
#  calendarable_id      :integer
#  calendarable_type    :string(255)
#  created_at           :datetime
#  updated_at           :datetime
#  name                 :string(255)
#  company_id           :integer
#  creator_id           :integer
#  updater_id           :integer
#
# Indexes
#
#  calendars_idx1  (calendarable_id,calendarable_type)
#
