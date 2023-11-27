class AddDefaultValueToArrivalAndDockingDayColumnInStopSchedules < ActiveRecord::Migration
  def change
    change_column :stop_schedules, :arrival_day, :integer, default: 1
    change_column :stop_schedules, :dock_day, :integer, default: 1
  end
end
