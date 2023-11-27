class AddPickupCalendarIdAndDeliveryCalendarIdToPickupCalendars < ActiveRecord::Migration
  def change
    add_column :pickup_calendars, :pickup_calendar_id, :integer
    add_column :pickup_calendars, :delivery_calendar_id, :integer
  end
end
