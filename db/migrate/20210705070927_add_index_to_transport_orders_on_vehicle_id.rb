class AddIndexToTransportOrdersOnVehicleId < ActiveRecord::Migration
  def up
    add_index :transport_orders, :vehicle_id unless index_exists?(:transport_orders, :vehicle_id)
  end

  def down
    return # Nitin changed it so that it doesn't remove this index. Some prod server already has this index
  end
end
