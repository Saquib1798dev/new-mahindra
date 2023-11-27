class EnhanceChallansForTripDetails < ActiveRecord::Migration
  def change
    add_column :transport_orders, :distance_ran, :decimal, :precision => 12, :scale => 3
    add_column :transport_orders, :odometer_start, :decimal, :precision => 12, :scale => 3
    add_column :transport_orders, :odometer_end, :decimal, :precision => 12, :scale => 3
    add_column :transport_orders, :extra_hours, :decimal, :precision => 12, :scale => 3
  end
end
