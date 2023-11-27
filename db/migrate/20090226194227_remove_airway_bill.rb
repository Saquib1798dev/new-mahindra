class RemoveAirwayBill < ActiveRecord::Migration
  def self.up
    drop_table :airway_bills
  end

  def self.down
  end
end
