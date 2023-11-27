class AddAdditionalHoursColumnInTransportOrderExtension < ActiveRecord::Migration
  def up
  	add_column :transport_order_extensions, :total_hours_ran, :decimal, :precision => 12, :scale => 3
  	add_column :transport_order_extensions, :over_time_in_hours, :decimal, :precision => 12, :scale => 3
  	add_column :contracts, :free_hours_per_day, :decimal, :precision => 12, :scale => 3
  end

  def down
  	remove_column :transport_order_extensions, :total_hours_ran
  	remove_column :transport_order_extensions, :over_time_in_hours
  	remove_column :contracts, :free_hours_per_day
  end
end
