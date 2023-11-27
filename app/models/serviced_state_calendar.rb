class ServicedStateCalendar < ActiveRecord::Base
  attr_accessor                 :name
  belongs_to                    :serviced_state
  belongs_to                    :provided_service_option
  belongs_to                    :pickup_calendar, class_name: 'Calendar', foreign_key: :pickup_calendar_id
  belongs_to                    :delivery_calendar, class_name: 'Calendar', foreign_key: :delivery_calendar_id
  has_one                       :state, through: :serviced_state
  validates_presence_of         :serviced_state_id, :provided_service_option_id

  def name
    state.name
  end
end

# == Schema Information
#
# Table name: serviced_state_calendars
#
#  id                         :integer          not null, primary key
#  serviced_state_id          :integer
#  provided_service_option_id :integer
#  pickup_calendar_id         :integer
#  delivery_calendar_id       :integer
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime         not null
#  updated_at                 :datetime         not null
#
# Indexes
#
#  idx_serviced_state_calendars_on_serviced_state_pso  (serviced_state_id,provided_service_option_id)
#
