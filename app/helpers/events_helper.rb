# == Schema Information
#
# Table name: events
#
#  id                         :integer          not null, primary key
#  eventable_type             :string(255)
#  eventable_id               :integer
#  description                :string(255)
#  event_severity             :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  event_type                 :string(50)
#  reported_by                :string(100)
#  event_location             :string(100)
#  occurred_at                :datetime
#  event_location_facility_id :integer
#  event_master_record_id     :integer
#  is_notifiable              :boolean          default(FALSE)
#  temperature                :float
#  lat                        :decimal(10, 7)
#  lng                        :decimal(10, 7)
#
# Indexes
#
#  index_events_on_eventable_id_and_eventable_type  (eventable_id,eventable_type)
#

module EventsHelper
  def eventable_reference(eventable)
    if eventable.present?
      if eventable.is_a?(User)
        "--"
      elsif eventable.is_a?(Request)
        reference_number(eventable)
      elsif eventable.is_a?(Response)
        reference_number(eventable.request)
      elsif eventable.is_a?(Inventory)
        eventable.message_reference
      else
        eventable.number
      end
    end
  end

  def show_or_hide_event_facility_list(event)
    unless event.try(:at_city?) || event.try(:at_vendor_facility?)
      ''
    else
      'style="display: none;"'.html_safe #Safe
    end
  end

  def show_or_hide_event_location(event)
    if event.try(:at_city?)
      ''
    else
      'style="display: none;"'.html_safe #Safe
    end
  end

  def show_or_hide_vendor_facility_list(event)
    if event.try(:at_vendor_facility?)
      ''
    else
      'style="display: none;"'.html_safe #Safe
    end
  end
end
