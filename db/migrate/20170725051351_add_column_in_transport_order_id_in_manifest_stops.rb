class AddColumnInTransportOrderIdInManifestStops < ActiveRecord::Migration
  def up
  	add_column :manifest_stops, :transport_order_id, :integer
  end

  def down
  	remove_column :manifest_stops, :transport_order_id
  end
end
