class CreateContractLanes < ActiveRecord::Migration
  def self.up
    create_table :contract_lanes do |t|
      t.column :lane_priority, :string
      t.column :origin_city, :string
      t.column :destination_city, :string
      t.column :type_of_vehicle, :string
      t.column :rate, :string
      t.column :additional_rate, :string
      t.column :trasit_time, :string
      t.column :fine_for_delay, :string
      t.column :rate_per_tonne_km, :string
      t.column :retention_per_day, :string 

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :contract_lanes
  end
end
