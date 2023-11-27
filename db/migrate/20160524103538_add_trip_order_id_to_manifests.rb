class AddTripOrderIdToManifests < ActiveRecord::Migration
  def change
    add_column :manifests, :trip_order_id, :integer
  end
end
