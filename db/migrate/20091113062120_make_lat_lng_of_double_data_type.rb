class MakeLatLngOfDoubleDataType < ActiveRecord::Migration
  def self.up
    remove_column :cities, :lat
    remove_column :cities, :lng
    add_column    :cities, :lat, :float, :limit => 25
    add_column    :cities, :lng, :float, :limit => 25
  end

  def self.down
    remove_column :cities, :lat
    remove_column :cities, :lng
    add_column    :cities, :lat, :float, :limit => 25
    add_column    :cities, :lng, :float, :limit => 25
  end
end
