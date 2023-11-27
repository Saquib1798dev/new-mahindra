class AirportsRegions < ActiveRecord::Migration
  def self.up
    create_table :airports_regions do |t|
      t.integer :airport_id
      t.integer :region_id
    end
  end

  def self.down
    drop_table :airports_regions
  end
end
