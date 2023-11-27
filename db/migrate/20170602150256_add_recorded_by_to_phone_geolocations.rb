class AddRecordedByToPhoneGeolocations < ActiveRecord::Migration
  def change
  	add_column :phone_geolocations, :recorded_by, :string
  end
end
