class AddUserIdToAttachedVehicles < ActiveRecord::Migration
  def change
    add_column :attached_vehicles, :user_id, :integer
  end
end
