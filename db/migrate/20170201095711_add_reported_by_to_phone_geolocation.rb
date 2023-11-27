class AddReportedByToPhoneGeolocation < ActiveRecord::Migration
  def change
    add_column :phone_geolocations, :reported_by, :string
  end
end
