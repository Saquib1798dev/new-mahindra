class AddDefaultTripServiceIdToCoordinatePairs < ActiveRecord::Migration
  def change
    add_column :coordinate_pairs, :default_trip_service_id, :integer
  end
end
