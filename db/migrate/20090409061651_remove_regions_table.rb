class RemoveRegionsTable < ActiveRecord::Migration
  def self.up
    drop_table :regions
    drop_table :airports_regions
  end

  def self.down
  end
end
