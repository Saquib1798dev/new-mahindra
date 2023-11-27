class CreateTruckTypes < ActiveRecord::Migration
  def self.up
    create_table :truck_types do |t|
      t.string :name
      t.timestamps
    end
  end

  def self.down
    drop_table :truck_types
  end
end
