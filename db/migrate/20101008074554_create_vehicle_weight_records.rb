class CreateVehicleWeightRecords < ActiveRecord::Migration
  def self.up
    create_table :vehicle_weight_records do |t|
    t.integer      :transport_order_id
	  t.integer      :weight_recorded_at_facility_id
	  t.float        :gross_weight
	  t.string       :gross_weight_measure, :limit => 10
	  t.datetime     :gross_weight_time
	  t.string       :gross_weight_reported_by, :limit => 40
	  t.integer      :gross_weight_recorded_by_id
	  t.float        :tare_weight
	  t.string       :tare_weight_measure, :limit => 10
	  t.datetime     :tare_weight_time
	  t.string       :tare_weight_reported_by, :limit => 40
	  t.integer      :tare_weight_recorded_by_id
	  t.userstamps
      t.timestamps
    end
	add_column :facilities, :provides_weighing_service, :boolean, :default => false
  end

  def self.down
	remove_column :facilities, :provides_weighing_service
    drop_table     :vehicle_weight_records
  end
end
