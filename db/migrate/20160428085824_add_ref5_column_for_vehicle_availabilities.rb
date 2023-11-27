class AddRef5ColumnForVehicleAvailabilities < ActiveRecord::Migration
  def up
  	add_column :vehicle_availabilities, :ref5, :string
  end

  def down
  	remove_column :vehicle_availabilities, :ref5
  end
end
