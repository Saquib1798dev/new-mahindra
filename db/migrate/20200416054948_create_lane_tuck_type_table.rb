class CreateLaneTuckTypeTable < ActiveRecord::Migration
   def change
    create_table :lane_truck_types do |t|
      t.integer :lane_service_id
  	  t.integer :truck_category_id
      t.integer :transit_days
      t.integer :transit_hours
  	  t.timestamps
      t.userstamps
    end
  end

  def self.down
    drop_table :lane_truck_types
  end
end
