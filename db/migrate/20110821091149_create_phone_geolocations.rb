class CreatePhoneGeolocations < ActiveRecord::Migration
  def self.up
    create_table :phone_geolocations do |t|
      t.string :phone_number, :limit=>20
      t.timestamp :logged_at
      t.decimal :lat , :precision => 10 , :scale => 7 
      t.decimal :lng , :precision => 10 , :scale => 7 
      t.timestamps
    end
  end

  def self.down
    drop_table :phone_geolocations
  end
end
