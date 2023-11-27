class CreateManifests < ActiveRecord::Migration
  def self.up
    create_table :manifests do |t|
      t.string  :number, :limit => 25
      t.string  :vehicle_number, :string, :limit => 15
      t.integer :origin_facility_id
      t.integer :final_destination_facility_id
      t.integer :service_provider_id
      t.string  :status, :limit => 15
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :manifests
  end
end
