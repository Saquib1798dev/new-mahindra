class FixSpellingMistake < ActiveRecord::Migration
  def up
    rename_column :events, :temprature, :temperature
    rename_column :phone_geolocations, :temprature, :temperature
  end

  def down
    rename_column :events, :temperature, :temprature
    rename_column :phone_geolocations, :temperature, :temprature
  end
end
