class RenameLatitudeAndLongitudeToLatLng < ActiveRecord::Migration
  def self.up
    remove_column :cities, :latitude
    remove_column :cities, :longitude
    add_column :cities, :lat, :decimal
    add_column :cities, :lng, :decimal
  end

  def self.down
    add_column :cities, :longitude, :float
    add_column :cities, :longitude, :float
    remove_column :cities, :lat
    remove_column :cities, :lng
  end
end
