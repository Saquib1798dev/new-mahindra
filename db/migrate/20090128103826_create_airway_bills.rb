class CreateAirwayBills < ActiveRecord::Migration
  def self.up
    create_table :airway_bills do |t|

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :airway_bills
  end
end
