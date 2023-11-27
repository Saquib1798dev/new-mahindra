class AddIsPickupRecordedToLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :is_pickup_recorded, :boolean
  end

  def self.down
    remove_column :lrs, :is_pickup_recorded
  end
end
