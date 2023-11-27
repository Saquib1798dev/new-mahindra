class RemoveUnneededColumnsFromEvents < ActiveRecord::Migration
  def self.up
    drop_table :events
    create_table :events do |t|
      t.integer  :consignment_id
      t.string   :reported_by
      t.datetime :occured_at
      t.text     :notes
      t.string   :stage

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :events
    create_table "events", :force => true do |t|
      t.integer  "consignment_id"
      t.integer  "trip_id"
      t.integer  "lr_id"
      t.integer  "created_by"
      t.string   "reported_by"
      t.string   "location"
      t.datetime "occured_at"
      t.string   "description"
      t.string   "event_type",             :limit => 10
      t.datetime "created_at"
      t.datetime "updated_at"
      t.text     "notes"
      t.string   "distance_from_location"
      t.integer  "creator_id"
      t.integer  "updater_id"
      t.string   "severity",               :limit => 10
      t.integer  "stage"
      t.datetime "finished_at"
      t.boolean  "before_after"
    end
  end
end
