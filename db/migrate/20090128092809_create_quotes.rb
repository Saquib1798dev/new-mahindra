class CreateQuotes < ActiveRecord::Migration
  def self.up
    create_table :quotes do |t|
      t.integer :shipper_id
      t.integer :origin_facility_id
      t.integer :destination_facility_id
      t.string :origin_nearest_airport
      t.string :destination_nearest_airport
      t.string :origin_nearest_seaport
      t.string :destination_nearest_seaport
      t.boolean :is_pickup_from_door
      t.boolean :is_drop_to_door
      t.datetime :pickup_requested_at
      t.datetime :delivery_requested_at
      t.string :status
      t.boolean :is_domestic
      t.string :mode
      t.datetime :expires_at

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :quotes
  end
end
