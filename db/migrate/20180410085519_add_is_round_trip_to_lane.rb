class AddIsRoundTripToLane < ActiveRecord::Migration
  def self.up
  	add_column :coordinate_pairs, :is_round_trip, :boolean 
    Lane.where('destination_coordinate_id = origin_coordinate_id').update_all(is_round_trip: true)
  end

  def self.down
  	remove_column :coordinate_pairs, :is_round_trip
  end
end
