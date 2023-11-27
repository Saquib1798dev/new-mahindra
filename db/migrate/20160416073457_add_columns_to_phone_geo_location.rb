class AddColumnsToPhoneGeoLocation < ActiveRecord::Migration
  def change
    add_column :phone_geolocations, :gps_device_identifier, :string, limit: 256
    add_column :phone_geolocations, :shipment_identifier, :string, limit: 256
    add_column :phone_geolocations, :eventable_type, :string, limit: 64
    add_column :phone_geolocations, :eventable_id, :integer
    add_column :phone_geolocations, :vehicle_number, :string, limit: 16
    add_column :phone_geolocations, :vehicle_service_provider_id, :integer
    add_column :phone_geolocations, :event_location_facility_id, :integer
    add_column :phone_geolocations, :event_recorded, :boolean, default: false
  end
end
