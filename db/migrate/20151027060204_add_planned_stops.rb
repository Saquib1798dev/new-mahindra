class AddPlannedStops < ActiveRecord::Migration
  def change
    create_table :planned_stops do |t|
      t.integer   :manifest_id
      t.integer   :sequence
      t.integer   :facility_id
      t.integer   :service_provider_facility_id
      t.boolean   :visible, default: true
      t.integer   :stop_sequence_id
      t.boolean   :dispatch_pending, default: false
      t.boolean   :unload_pending, default: false
      t.datetime  :exp_arrival_time
      t.datetime  :act_arrival_time
      t.datetime  :exp_departure_time
      t.datetime  :act_departure_time
      t.integer   :creator_id
      t.integer   :updater_id
      t.timestamps
    end
  end
end
