class CreateDeliveries < ActiveRecord::Migration
  def self.up
    create_table :deliveries do |t|
      t.integer  :consignment_id
      t.integer   :supervised_by
      t.string   :reported_by
      t.datetime :vehicle_arrived_at
      t.datetime :finished_at
      t.text     :notes

      t.integer  :creator_id
      t.integer  :updater_id
      t.timestamps
    end
  end

  def self.down
    drop_table :deliveries
  end
end
