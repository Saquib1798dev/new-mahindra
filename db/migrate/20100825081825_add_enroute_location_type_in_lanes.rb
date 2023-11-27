class AddEnrouteLocationTypeInLanes < ActiveRecord::Migration
  def self.up
    add_column :coordinate_pairs, :enroute_location_type, :string, :limit => 30
    rename_column :coordinate_pairs, :should_consider_enroute_locations, :should_consider_enroute_locations_old_flag
    Lane.transaction do
      Lane.all.map do |lane|
        if lane.should_consider_enroute_locations_old_flag == true
          lane.update_attribute(:enroute_location_type, Lane::ANY_ENROUTE_LOCATION)
        else
          lane.update_attribute(:enroute_location_type, Lane::NO_ENROUTE_LOCATION)
        end
      end
    end
  end

  def self.down
    rename_column :coordinate_pairs, :should_consider_enroute_locations_old_flag, :should_consider_enroute_locations
    remove_column :coordinate_pairs, :enroute_location_type
  end
end
