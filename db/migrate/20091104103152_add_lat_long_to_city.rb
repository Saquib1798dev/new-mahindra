class AddLatLongToCity < ActiveRecord::Migration
  def self.up
    remove_column :cities, :country_id
    add_column    :cities, :latitude,  :float
    add_column    :cities, :longitude, :float
  end

  def self.down
    remove_column    :cities, :latitude
    remove_column    :cities, :longitude
  end
end
