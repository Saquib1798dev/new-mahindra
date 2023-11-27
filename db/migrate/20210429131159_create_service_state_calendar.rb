class CreateServiceStateCalendar < ActiveRecord::Migration
  def up
    remove_column :serviced_states, :pickup_calendar_id if column_exists?(:serviced_states, :pickup_calendar_id)
    remove_column :serviced_states, :delivery_calendar_id if column_exists?(:serviced_states, :delivery_calendar_id)
    create_table :serviced_state_calendars, :force => true do |t|
      t.integer  :serviced_state_id
      t.integer  :provided_service_option_id
      t.integer  :pickup_calendar_id
      t.integer  :delivery_calendar_id
      t.userstamps
      t.timestamps
    end

    add_index "serviced_state_calendars", ["serviced_state_id", "provided_service_option_id"], :name => "idx_serviced_state_calendars_on_serviced_state_pso"
  end

  def down
    drop_table :serviced_state_calendars
  end
end
