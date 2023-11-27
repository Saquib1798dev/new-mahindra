class GpsApiSupport < ActiveRecord::Migration
  def up
    create_table :gps_devices do |t|
      t.integer :service_provider_id
      t.string  :identifier, limit: 256
      t.userstamps
      t.timestamps
    end

    create_table :transport_order_extensions do |t|
      t.integer :transport_order_id
      t.integer :gps_device_id
      t.string  :current_location_string, limit: 256
      t.userstamps
      t.timestamps
    end

    add_column  :phone_geolocations, :gps_device_id, :integer
    add_column  :phone_geolocations, :event_type, :string, limit: 50
    add_column  :phone_geolocations, :event_location, :string, limit: 256
    add_column  :companies, :gps_integration_class, :string, limit: 48
    add_column  :vehicles, :gps_device_id, :integer
    remove_column :vehicles, :gps_unit_identifier
  end

  def down
    drop_table :gps_devices
    drop_table :transport_order_extensions
    remove_column  :phone_geolocations, :gps_device_id
    remove_column  :phone_geolocations, :event_type
    remove_column  :phone_geolocations, :event_location
    remove_column  :companies, :gps_integration_class
    remove_column  :vehicles, :gps_device_id
    add_column  :vehicles, :gps_unit_identifier, :string
  end
end
