class AddFacilityIdToManifestStops < ActiveRecord::Migration
  def self.up
  	add_column :manifest_stops, :facility_id, :integer
  end

  def self.down
  	remove_column :manifest_stops, :facility_id
  end
end
