class AddTempToGps < ActiveRecord::Migration
  def change
    add_column :events, :temprature, :float
    add_column :events, :lat, :decimal, precision: 10, scale: 7
    add_column :events, :lng, :decimal, precision: 10, scale: 7
    add_column :phone_geolocations, :temprature, :float
  end
end
