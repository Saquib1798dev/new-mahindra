class AddColumnGoogleDistanceOnTransportOrderExtension < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :google_computed_distance, :decimal, :precision => 12, :scale => 3 unless column_exists?(:transport_order_extensions, :google_computed_distance)
  end

  def down
    remove_column :transport_order_extensions, :google_computed_distance if column_exists?(:transport_order_extensions, :google_computed_distance) 
  end
end
