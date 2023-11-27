class IncreaseCharacterLimitForStopAreaAndStopCompanyInManifestStops < ActiveRecord::Migration
  def up
  	execute "ALTER TABLE manifest_stops MODIFY stop_area VARCHAR(305)"
  	execute "ALTER TABLE manifest_stops MODIFY stop_company VARCHAR(305)"
  end

  def down
  	execute "ALTER TABLE manifest_stops MODIFY stop_area VARCHAR(50)"
  	execute "ALTER TABLE manifest_stops MODIFY stop_company VARCHAR(50)"
  end
end
