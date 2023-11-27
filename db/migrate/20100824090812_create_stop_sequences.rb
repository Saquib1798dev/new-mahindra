class CreateStopSequences < ActiveRecord::Migration
  def self.up
    create_table :stop_sequences do |t|
      t.integer     :static_route_id
      t.integer     :facility_id
      t.integer     :position
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :stop_sequences
  end
end
