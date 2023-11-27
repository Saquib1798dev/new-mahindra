class Waypoints < ActiveRecord::Migration
  def up
    create_table :waypoints do |t|
      t.string      :name, limit: 256
      t.string      :address, limit: 512
      t.string      :city, limit: 50
      t.string      :state, limit: 50
      t.userstamps
      t.timestamps
    end

    create_table :waypoint_mappings do |t|
      t.integer        :coordinate_pair_id
      t.integer        :waypoint_id
      t.integer        :sequence
      t.integer        :hours_from_origin
      t.integer        :minutes_from_origin
      t.userstamps
      t.timestamps
    end
  end

  def down
    drop_table :waypoints
    drop_table :waypoint_mappings
  end
end
