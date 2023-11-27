class CreateLanePlanningAttributes < ActiveRecord::Migration
  def self.up
    if !(ActiveRecord::Base.connection.table_exists? 'lane_planning_attributes' )
      create_table  :lane_planning_attributes do |t|
        t.integer   :lane_id
        t.integer   :truck_category_id
        t.decimal   :cluster_radius
        t.string    :planning_algorithm
        t.boolean   :auto_create_trip, :default => false
        t.userstamps
        t.timestamps
      end
    end
  end

  def self.down
    drop_table :lane_planning_attributes
  end
end
