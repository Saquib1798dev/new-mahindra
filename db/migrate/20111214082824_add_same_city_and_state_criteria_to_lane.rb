class AddSameCityAndStateCriteriaToLane < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :any_location_in_origin_city, :boolean, :default => false
    add_column :coordinate_pairs, :any_location_in_origin_state, :boolean, :default => false
    add_column :coordinate_pairs, :any_location_in_destination_city, :boolean, :default => false
    add_column :coordinate_pairs, :any_location_in_destination_state, :boolean, :default => false
  end

  def self.down
    remove_column :coordinate_pairs, :any_location_in_origin_city
    remove_column :coordinate_pairs, :any_location_in_origin_state
    remove_column :coordinate_pairs, :any_location_in_destination_city
    remove_column :coordinate_pairs, :any_location_in_destination_state
  end
end
