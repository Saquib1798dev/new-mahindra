class CreateVehicleAvailabilities < ActiveRecord::Migration
  def self.up
    create_table :vehicle_availabilities do |t|
      t.integer   :service_provider_id
      t.integer   :creator_company_id
      t.integer   :vehicle_id
      t.string    :vehicle_number, :limit => 15
      t.integer   :truck_category_id
      t.datetime  :available_date
      t.datetime  :expiry_date
      t.string    :available_at_facility_id
      t.string    :available_at_city, :limit => 50
      t.string    :available_at_state, :limit => 20
      t.integer   :coordinate_id
      t.integer   :driver_name
      t.integer   :driver_mobile_number
      t.integer   :lane_id
      t.string    :current_location, :limit => 50
      t.string    :status, :limit => 15
      t.string    :notes
      t.userstamps
      t.timestamps
    end
    add_index  :vehicle_availabilities, [:status]
  end

  def self.down
    remove_index  :vehicle_availabilities, [:status]
    drop_table :vehicle_availabilities
  end
end
