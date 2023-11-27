class AddIndexesForCalendarTables < ActiveRecord::Migration
  def up
    add_index "calendars", ["calendarable_id", "calendarable_type"], name: "calendars_idx1"
    add_index "calendar_exceptions", ["calendar_id", "exception_type", "effective_on"], name: "calendar_exceptions_idx1"
  end

  def down
  end
end
