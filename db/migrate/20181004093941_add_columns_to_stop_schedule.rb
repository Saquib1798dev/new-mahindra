class AddColumnsToStopSchedule < ActiveRecord::Migration
  def up 
    add_column :stop_schedules, :docking_time, :string unless column_exists?(:stop_schedules, :docking_time)
    add_column :stop_schedules, :tolerance_time, :string unless column_exists?(:stop_schedules, :tolerance_time)
    add_column :stop_schedules, :schedule_code, :string unless column_exists?(:stop_schedules, :schedule_code)
    StopSchedule.update_all(schedule_code: "DEFAULT")
  end

  def down
    remove_column :stop_schedules, :docking_time if column_exists?(:stop_schedules, :docking_time)
    remove_column :stop_schedules, :tolerance_time if column_exists?(:stop_schedules, :tolerance_time)
    remove_column :stop_schedules, :schedule_code if column_exists?(:stop_schedules, :schedule_code)
  end
end
