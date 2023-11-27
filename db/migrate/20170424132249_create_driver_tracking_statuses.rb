class CreateDriverTrackingStatuses < ActiveRecord::Migration
  def change
    create_table :driver_tracking_statuses do |t|
      t.integer :driver_id
      t.integer :challan_id
      t.string :driver_number
      t.string :tracking_status
      t.datetime :closed_time

      t.timestamps
    end
  end
end
