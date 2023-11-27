class AddGeneralEventMasterRecordForVo < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "GENERAL", entity_type: "VehicleOrder")
  end

  def down
    EventMasterRecord.where(name: "GENERAL", entity_type: "VehicleOrder").map(&:destroy)
  end
end
