class CreateRegionDetails < ActiveRecord::Migration
  def up
    create_table :region_details do |t|
      t.integer :region_id
      t.integer	:pincode
      t.string :city
      t.string :state
      t.timestamps
    end
  end
  def down
  	drop_table :region_details
  end
end
