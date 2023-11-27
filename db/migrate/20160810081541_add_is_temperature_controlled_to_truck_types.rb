class AddIsTemperatureControlledToTruckTypes < ActiveRecord::Migration
  def change
    add_column :truck_types, :is_temperature_controlled, :boolean
  end
end
