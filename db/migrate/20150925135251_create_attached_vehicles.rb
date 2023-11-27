class CreateAttachedVehicles < ActiveRecord::Migration
  def change
    create_table :attached_vehicles do |t|
      t.integer :service_provider_id
      t.integer :service_receiver_id
      t.integer :vehicle_id
      t.integer :contract_id
      t.datetime :starts_at
      t.datetime :ends_at
      t.integer :facility_id

      t.timestamps
    end
  end
end
