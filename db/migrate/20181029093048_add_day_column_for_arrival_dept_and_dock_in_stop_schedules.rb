class AddDayColumnForArrivalDeptAndDockInStopSchedules < ActiveRecord::Migration
  def up
    add_column :stop_schedules, :arrival_day, :integer unless column_exists?(:stop_schedules, :arrival_day)
    add_column :stop_schedules, :dock_day, :integer unless column_exists?(:stop_schedules, :dock_day)
    rename_column :stop_schedules, :day, :departure_day if column_exists?(:stop_schedules, :day)
    update_new_column_values
  end

  def down
    remove_column :stop_schedules, :arrival_day if column_exists?(:stop_schedules, :arrival_day)
    remove_column :stop_schedules, :dock_day if column_exists?(:stop_schedules, :dock_day)
    rename_column :stop_schedules, :departure_day, :day if column_exists?(:stop_schedules, :departure_day)
  end

  def update_new_column_values
    StopSchedule.all.each do |ss|
      _day = ss.departure_day
      next if _day.nil?
      ss.update_attributes(arrival_day: _day.to_i, dock_day: _day.to_i)
    end
  end

end
