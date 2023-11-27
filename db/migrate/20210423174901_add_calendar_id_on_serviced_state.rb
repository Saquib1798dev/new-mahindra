class AddCalendarIdOnServicedState < ActiveRecord::Migration
  def up
    add_column :serviced_states, :pickup_calendar_id, :integer
    add_column :serviced_states, :delivery_calendar_id, :integer
  end

  def down
    remove_column :serviced_states, :pickup_calendar_id
    remove_column :serviced_states, :delivery_calendar_id
  end
end
