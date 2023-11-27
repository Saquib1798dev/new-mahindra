class CreateAirlines < ActiveRecord::Migration
  def self.up
    create_table :airlines do |t|
      t.string :code, :limit => 5
      t.string :name 

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :airlines
  end
end
