class AddSourceDestinationAirportIdsInQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :origin_airport_id, :integer
    add_column :quotes, :destination_airport_id, :integer
  end

  def self.down
    remove_column :quotes, :origin_airport_id
    remove_column :quotes, :destination_airport_id
  end
end
