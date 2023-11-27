class AddTripLevelBillingToLanes < ActiveRecord::Migration
  def change
    add_column :coordinate_pairs, :trip_level_billing, :boolean, default: false
  end
end
