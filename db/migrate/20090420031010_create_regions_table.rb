class CreateRegionsTable < ActiveRecord::Migration
  def self.up
    create_table :regions do |t|
      t.string :name

      t.timestamps
    end
    create_table :airports_regions do |t|
      t.integer :region_id
      t.integer :airport_id
    end
  end

  def self.down
    drop_table :regions
    drop_table :airports_regions
  end
end
