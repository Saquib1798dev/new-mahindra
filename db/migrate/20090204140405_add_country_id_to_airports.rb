class AddCountryIdToAirports < ActiveRecord::Migration
  def self.up
    remove_column :airports, :country
    add_column :airports, :country_id, :integer
  end

  def self.down
    add_column :airports, :country, :string
    remove_column :airports, :country_id
  end
end
