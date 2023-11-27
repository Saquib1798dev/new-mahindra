class CreateAirlineRates < ActiveRecord::Migration
  def self.up
    create_table :airline_rates do |t|
      t.integer :airline_id
      t.timestamp :validity_starts_at
      t.timestamp :validity_ends_at
      t.integer :origin_airport_id
      t.integer :destination_region_id
      t.integer :cargo_class_id
      t.float :minimum_rate
      t.float :normal_rate

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :airline_rates
  end
end
