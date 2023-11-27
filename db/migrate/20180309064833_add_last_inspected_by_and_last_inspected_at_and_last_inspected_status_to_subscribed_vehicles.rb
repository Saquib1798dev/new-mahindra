class AddLastInspectedByAndLastInspectedAtAndLastInspectedStatusToSubscribedVehicles < ActiveRecord::Migration
  def change
    add_column :subscribed_vehicles, :last_inspected_by, :string
    add_column :subscribed_vehicles, :last_inspected_at, :datetime
    add_column :subscribed_vehicles, :last_inspected_status, :string
    add_column :subscribed_vehicles, :last_inspected_lat, :string
    add_column :subscribed_vehicles, :last_inspected_lng, :string    
  end
end
