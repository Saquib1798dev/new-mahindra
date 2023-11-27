class CreateStopSchedules < ActiveRecord::Migration
  def change
    create_table :stop_schedules do |t|
      t.integer :lane_id
      t.string :stop_type, limit: 16
      t.integer :stop_id
      t.string :arrival_time, limit: 10
      t.string :departure_time, limit: 10
      t.integer :day, default: 1

      t.timestamps
    end
  end
end
