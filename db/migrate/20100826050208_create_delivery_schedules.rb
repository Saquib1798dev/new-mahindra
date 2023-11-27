class CreateDeliverySchedules < ActiveRecord::Migration
  def self.up
    create_table :trip_schedules do |t|
      t.integer     :origin_facility_id
      t.integer     :destination_facility_id
      t.string      :days_of_week, :limit => 20
      t.integer     :number_of_deliveries
      t.userstamps
      t.timestamps
    end
    add_index :trip_schedules, :origin_facility_id
    add_index :trip_schedules, :destination_facility_id
  end

  def self.down
    remove_index :trip_schedules, :destination_facility_id
    remove_index :trip_schedules, :origin_facility_id
    drop_table   :trip_schedules
  end
end
