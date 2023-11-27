class CreateShipperOfflineDiscounts < ActiveRecord::Migration
  def self.up
    create_table :shipper_offline_discounts do |t|
      t.integer :shipper_id
      t.integer :origin_airport_id
      t.integer :destination_region_id
      t.integer :airline_id
      t.float :percentage_discount

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :shipper_offline_discounts
  end
end
