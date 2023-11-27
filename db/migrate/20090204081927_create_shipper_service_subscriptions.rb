class CreateShipperServiceSubscriptions < ActiveRecord::Migration
  def self.up
    create_table :shipper_service_subscriptions do |t|
      t.integer :shipper_id
      t.string :service_type

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :shipper_service_subscriptions
  end
end
