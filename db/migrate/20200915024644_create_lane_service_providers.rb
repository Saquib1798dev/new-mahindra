class CreateLaneServiceProviders < ActiveRecord::Migration
  def up
    unless table_exists?(:lane_service_providers)
      create_table :lane_service_providers do |t|
        t.integer :lane_id
        t.integer :service_provider_id
        t.integer :priority, :default => 9999 

        t.timestamps
        t.userstamps
      end      
    end
  end

  def down
    drop_table :lane_service_providers if table_exists?(:lane_service_providers)
  end
end
