class RemoveDefaultFromMapDistanceInCoordinatePairs < ActiveRecord::Migration
  def self.up
    execute 'alter table coordinate_pairs alter map_distance drop default'
  end

  def self.down
  end
end
