class CreateTrips < ActiveRecord::Migration
  def self.up
    create_table :trips do |t|
      t.integer :vehicle_id
      t.integer :driver_id
      t.integer :second_driver_id
      t.text :notes
      t.integer :route_id

      t.timestamps
    end
  end

  def self.down
    drop_table :trips
  end
end
