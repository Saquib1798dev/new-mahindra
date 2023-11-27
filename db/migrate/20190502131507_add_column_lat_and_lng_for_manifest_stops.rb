class AddColumnLatAndLngForManifestStops < ActiveRecord::Migration
  def up
    add_column :manifest_stops, :lat, :decimal, :precision=>10, :scale=>8 unless column_exists?(:manifest_stops, :lat)
    add_column :manifest_stops, :lng, :decimal, :precision=>10, :scale=>8 unless column_exists?(:manifest_stops, :lng)
  end

  def down
    remove_column :manifest_stops, :lat, :decimal if column_exists?(:manifest_stops, :lat)
    remove_column :manifest_stops, :lng, :decimal if column_exists?(:manifest_stops, :lng)
  end
end
