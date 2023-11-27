class CreateFuelLocationDetails < ActiveRecord::Migration
  def up
  	unless table_exists?(:fuel_location_details)
	    create_table :fuel_location_details do |t|
          t.integer    :fuel_location_id
          t.string     :location_name
          t.integer    :location_id
          t.userstamps
	      t.timestamps
	    end
	end
  end

  def down
  	drop_table :fuel_location_details if table_exists?(:fuel_location_details)
  end
end
