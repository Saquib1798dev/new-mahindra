class RemoveExecuteOnDaysFromTaskCalendars < ActiveRecord::Migration
  def up
    remove_column "ct_task_calendars", "days"
  end

  def down
    add_column "ct_task_calendars", "days", :string
  end
end
