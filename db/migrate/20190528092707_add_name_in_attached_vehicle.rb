class AddNameInAttachedVehicle < ActiveRecord::Migration
  def up
  	add_column :attached_vehicles, :name, :string
    add_column :attached_vehicles, :attached_vehicle_id, :integer
  	add_column :attached_vehicles, :truck_category_id,   :integer
  	create_table :dynamic_attached_vehicles do |t|
  		t.integer :attached_vehicle_id
      t.integer :vehicle_id
      t.integer :service_provider_id
  		t.integer :service_receiver_id
  		t.date    :attached_on
  		t.timestamps
  	end
    add_index :dynamic_attached_vehicles, [:attached_vehicle_id]
    AttachedVehicle.includes(:vehicle).update_all("attached_vehicles.truck_category_id=(select vehicles.truck_category_id from vehicles where vehicles.id = attached_vehicles.vehicle_id)")
  end

  def down
  	remove_column :attached_vehicles, :name
    remove_column :attached_vehicles, :attached_vehicle_id
  	remove_column :attached_vehicles, :truck_category_id
    remove_index  :dynamic_attached_vehicles, [:attached_vehicle_id]
  	drop_table :dynamic_attached_vehicles
  end
end
