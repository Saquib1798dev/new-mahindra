class AddDistanceAndDurationInManifestLr < ActiveRecord::Migration
  def up
  	add_column :manifest_stops, :distance, :float, default: 0.0
  	add_column :manifest_stops, :duration, :float, default: 0.0
  end

  def down
  	remove_column :manifest_stops, :distance
  	remove_column :manifest_stops, :duration
  end
end
