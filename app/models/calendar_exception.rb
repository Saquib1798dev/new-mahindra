class CalendarException < ActiveRecord::Base
  OPEN = 'open'
  CLOSED = 'closed'

  belongs_to :calendar
  before_save :ensure_effective_on_date_format

  validates_presence_of :exception_type, :effective_on
  validates_inclusion_of :exception_type, in: [OPEN, CLOSED]

  scope :exceptionally_open, -> { where(exception_type: OPEN) }
  scope :exceptionally_closed, -> { where(exception_type: CLOSED) }
  scope :on_date, ->(atime) { where(effective_on: atime.strftime("%d-%b-%Y")) }

  private
  def ensure_effective_on_date_format
    return unless effective_on.present?
    date = effective_on.respond_to?(:strftime) ? effective_on : Date.parse(effective_on)
    self.effective_on = date.strftime("%d-%b-%Y")
  end
end

# == Schema Information
#
# Table name: calendar_exceptions
#
#  id             :integer          not null, primary key
#  exception_type :string(10)
#  effective_on   :string(255)
#  reason         :string(255)
#  calendar_id    :integer
#  created_at     :datetime
#  updated_at     :datetime
#
# Indexes
#
#  calendar_exceptions_idx1  (calendar_id,exception_type,effective_on)
#
