class AddOriginDestCityStateToManifest < ActiveRecord::Migration
  def up
    add_column :manifests, :trip_origin_city, :string unless column_exists?(:manifests, :trip_origin_city)
    add_column :manifests, :trip_destination_city, :string unless column_exists?(:manifests, :trip_destination_city)
    add_column :manifests, :trip_origin_state, :string unless column_exists?(:manifests, :trip_origin_state)
    add_column :manifests, :trip_destination_state, :string unless column_exists?(:manifests, :trip_destination_state)
  end

  def down
    remove_column :manifests, :trip_origin_city if column_exists?(:manifests, :trip_origin_city)
    remove_column :manifests, :trip_destination_city if column_exists?(:manifests, :trip_destination_city)
    remove_column :manifests, :trip_origin_state if column_exists?(:manifests, :trip_origin_state)
    remove_column :manifests, :trip_destination_state if column_exists?(:manifests, :trip_destination_state)
  end
end
