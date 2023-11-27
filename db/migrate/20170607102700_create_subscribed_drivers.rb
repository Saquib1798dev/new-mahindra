class CreateSubscribedDrivers < ActiveRecord::Migration
  def change
    create_table :subscribed_drivers do |t|
      t.integer :driver_id
      t.integer :company_id
      t.userstamps
      t.timestamps
    end
  end
end
