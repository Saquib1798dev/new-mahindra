class AddLatLngUpdatedManuallyAndThroughInFacility < ActiveRecord::Migration
  def up
  	add_column :facilities, :lat_lng_updated_manually, :boolean
  	add_column :facilities, :created_through, :string
  	add_column :facilities, :updated_through, :string
  end

  def down
  	remove_column :facilities, [:lat_lng_updated_manually, :created_through, :updated_through]
  end
end
