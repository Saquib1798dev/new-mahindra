class RemovePrimaryKeyFromAirportsRegionsTable < ActiveRecord::Migration
  def self.up
    remove_column :airports_regions, :id
  end

  def self.down
    add_column :airports_regions, :id, :integer
  end
end
