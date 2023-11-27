class CreateInTransitUpdates < ActiveRecord::Migration
  def self.up
    create_table :in_transit_updates do |t|
      t.integer  :consignment_id
      t.string   :reported_by
      t.string   :location
      t.string   :distance_from_location
      t.boolean  :before_after
      t.string   :is_normal
      t.string   :severity
      t.string   :event_type
      t.datetime :occured_at
      t.text     :notes

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :in_transit_updates
  end
end
