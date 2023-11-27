class ChangeTypeToViewTypeInAttachedVehicle < ActiveRecord::Migration
  def up
  	rename_column :attached_vehicle_replacements, :type, :view_type
  end

  def down
  	rename_column :attached_vehicle_replacements, :view_type, :type
  end
end
