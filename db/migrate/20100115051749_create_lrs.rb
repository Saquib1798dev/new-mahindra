class CreateLrs < ActiveRecord::Migration
  def self.up
    create_table :lrs do |t|
      t.string     :number, :limit => 50
      t.boolean    :is_full_load
      t.text       :notes
      t.references :quote_service_provider_response
      t.integer    :service_provider_pickup_contact_id
      t.integer    :service_provider_delivery_contact_id
      t.integer    :vehicle_id
      t.integer    :driver1_id
      t.integer    :driver2_id
      t.integer    :loading_superviser_id
      t.string     :pickup_reported_by, :limit => 100
      t.datetime   :vehicle_arrived_at
      t.datetime   :loading_finished_at
      t.float      :total_weight
      t.text       :pickup_notes
      t.string     :pickup_location, :limit => 100
      t.integer    :delivered_by_driver_id
      t.integer    :delivered_by_vehicle_id
      t.string     :delivered_at_location, :limit => 100
      t.boolean    :is_damaged
      t.boolean    :is_shortage
      t.text       :delivery_notes
      t.string     :delivered_to_contact_name, :limit => 100
      t.string     :delivery_reported_by, :limit => 100
      t.datetime   :delivered_at
      t.datetime   :vehicle_arrived_at_destination_at
      t.integer    :creator_id
      t.integer    :updater_id
      t.timestamps
    end
  end

  def self.down
    drop_table :lrs
  end
end
