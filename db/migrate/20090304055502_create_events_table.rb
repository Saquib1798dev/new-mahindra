class CreateEventsTable < ActiveRecord::Migration
  def self.up
    create_table :events do |t|
      t.string  :eventable_type
      t.integer :eventable_id
      t.string :description
      t.string :event_severity

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :events
  end
end
