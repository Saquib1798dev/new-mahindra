class MovePriorityFromCalendarToTaskType < ActiveRecord::Migration
  def up
    remove_column :ct_task_calendars, :task_priority
    add_column :ct_task_types, :task_priority, :string, limit: 10, default: "normal"
  end

  def down
    add_column :ct_task_calendars, :task_priority, :string
    remove_column :ct_task_types, :task_priority
  end
end
