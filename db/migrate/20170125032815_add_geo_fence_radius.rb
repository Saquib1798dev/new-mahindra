class AddGeoFenceRadius < ActiveRecord::Migration
  def up
    add_column  :facilities, :geo_fence_radius,  :integer
    add_column  :waypoints,  :geo_fence_radius,  :integer
  end

  def down
    remove_column  :facilities, :geo_fence_radius
    remove_column  :waypoints,  :geo_fence_radius
  end
end
