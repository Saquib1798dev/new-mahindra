class AddNearestAirportToFacilities < ActiveRecord::Migration
  def self.up
    add_column :facilities, :nearest_airport, :integer
  end

  def self.down
    remove_column :facilities, :nearest_airport
  end
end
