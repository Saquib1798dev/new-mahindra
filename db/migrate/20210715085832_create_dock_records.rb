class CreateDockRecords < ActiveRecord::Migration
  def up
  unless table_exists?(:dock_records)
    create_table :dock_records do |t|
      t.integer :facility_id
      t.integer :location_id
      t.integer :trip_id
      t.integer :vehicle_id
      t.string  :status

      t.timestamps
    end
   end
  end

  def down
    if table_exists?(:dock_records)
      drop_table :dock_records
    end
  end
end
