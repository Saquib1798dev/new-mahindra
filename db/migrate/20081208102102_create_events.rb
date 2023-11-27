class CreateEvents < ActiveRecord::Migration
  def self.up
    create_table :events do |t|
      t.integer :consignment_id
      t.integer :trip_id
      t.integer :lr_id
      t.integer :created_by
      t.string :reported_by
      t.string :location
      t.datetime :occured_at
      t.string :description
      t.string :event_type

      t.timestamps
    end
  end

  def self.down
    drop_table :events
  end
end
