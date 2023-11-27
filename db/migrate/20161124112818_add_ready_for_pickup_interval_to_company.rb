class AddReadyForPickupIntervalToCompany < ActiveRecord::Migration
  def change
    add_column :companies, :ready_for_pickup_interval, :integer
  end
end
