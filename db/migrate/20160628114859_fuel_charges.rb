class FuelCharges < ActiveRecord::Migration
  def up
  	create_table :fuel_charges do |t|
  	  t.datetime :recorded_date
  	  t.integer  :fuel_location_id
  	  t.decimal	 :base_fuel_price, :precision => 12, :scale => 3
      t.boolean  :processed, :default => false
  	  t.userstamps
  	  t.timestamps
  	end
  end

  def down
  	drop_table :fuel_charges
  end
end
