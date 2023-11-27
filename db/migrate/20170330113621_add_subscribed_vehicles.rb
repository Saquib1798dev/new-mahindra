class AddSubscribedVehicles < ActiveRecord::Migration
  def up
    create_table  :subscribed_vehicles do |t|
      t.integer   :company_id
      t.integer   :vehicle_id
      t.userstamps
      t.timestamps
    end
  end

  def down
    drop_table :subscribed_vehicles
  end
end
