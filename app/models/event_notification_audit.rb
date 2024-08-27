class EventNotificationAudit < ActiveRecord::Base
  # stampable
  belongs_to            :event
  CHANNEL_TYPES         = [SMS, EMAIL, SHIPX_MESSAGE, OUTBOUND_API, CUSTOM_NOTIFY]
  validates_presence_of :channel_type, :in => CHANNEL_TYPES
end

# == Schema Information
#
# Table name: event_notification_audits
#
#  id           :integer          not null, primary key
#  event_id     :integer
#  channel_type :string(20)
#  sent_to      :string(255)
#  is_processed :boolean
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime
#  updated_at   :datetime
#
# Indexes
#
#  index_event_notification_audits_on_event_id  (event_id)
#
