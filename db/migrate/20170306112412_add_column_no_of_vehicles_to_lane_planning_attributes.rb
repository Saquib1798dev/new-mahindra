class AddColumnNoOfVehiclesToLanePlanningAttributes < ActiveRecord::Migration
  def self.up
    add_column :lane_planning_attributes, :no_of_vehicles, :integer
  end

  def self.down
   remove_column :lane_planning_attributes, :no_of_vehicles 
  end
end
