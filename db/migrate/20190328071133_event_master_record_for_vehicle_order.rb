class EventMasterRecordForVehicleOrder < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "DISPATCHED", entity_type: "VehicleOrder")
    EventMasterRecord.create(name: "DELIVERED", entity_type: "VehicleOrder")
  end

  def down
    EventMasterRecord.where(name: "DISPATCHED", entity_type: "VehicleOrder").map(&:destroy)
    EventMasterRecord.where(name: "DELIVERED", entity_type: "VehicleOrder").map(&:destroy)
  end
end
