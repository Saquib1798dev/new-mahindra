class ChangeNameOfPickupReadyAtToReadyForPickupAtInQuotes < ActiveRecord::Migration
  def self.up
    remove_column :quotes, :pickup_ready_at
    add_column    :quotes, :ready_for_pickup_at, :datetime
  end

  def self.down
    remove_column :quotes, :ready_for_pickup_at
    add_column    :quotes, :pickup_ready_at, :datetime
  end
end
