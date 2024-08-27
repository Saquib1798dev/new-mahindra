class EventNotificationSubscription < ActiveRecord::Base
  # stampable
  CORPORATE              = 'Corporate'
  PICKUP                 = 'Dispatch'
  DELIVERY               = 'Delivery'
  EVENT_LOCATION         = 'EventLocation'
  ROLE_TYPES             = [CORPORATE, PICKUP, DELIVERY, EVENT_LOCATION]
  ROLE_TYPES_DESCRIPTION = [["Corporate", CORPORATE], ["Consignor/Dispatch", PICKUP], ["Consignee/Delivery", DELIVERY], ["Event Location", EVENT_LOCATION]]
  DEFAULT_ROLE           = CORPORATE
  SERVICE_USER           = 'service_user'
  SERVICE_PROVIDER       = 'service_provider'
  COMPANY_ROLE_TYPES     = [SERVICE_USER, SERVICE_PROVIDER]
  belongs_to               :notification_master_record
  belongs_to               :company
  validates_inclusion_of   :role_type, :in => ROLE_TYPES
  validates_inclusion_of   :company_role_type, :in => COMPANY_ROLE_TYPES
  delegate                 :sequence_number, :name, :to => :notification_master_record

  attr_accessor            :is_subscribed, :is_new_record

  def is_new_record
    new_record? ? true : false
  end

  def self.company_type(company_role_type)
    company_role_type == SERVICE_USER ? 'shipper' : 'service_provider'
  end

  def notify_by_channel?(channel)
    case channel
    when EMAIL then by_email.present?
    when SMS then by_sms.present?
    when OUTBOUND_API then by_api.present?
    when CUSTOM_NOTIFY then by_custom.present?
    else by_shipx_message.present?
    end
  end
end

# == Schema Information
#
# Table name: event_notification_subscriptions
#
#  id                            :integer          not null, primary key
#  notification_master_record_id :integer
#  company_id                    :integer
#  role_type                     :string(50)
#  company_role_type             :string(20)
#  by_email                      :boolean
#  by_sms                        :boolean
#  by_shipx_message              :boolean
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime
#  updated_at                    :datetime
#  by_api                        :boolean
#  by_custom                     :boolean
#
# Indexes
#
#  index_event_notification_subscriptions_on_company_id  (company_id)
#  index_notification_subscriptions_master_id            (notification_master_record_id)
#
