class AddEventMasterRecordForChallanVehiclePlaced < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "VEHICLE_PLACED", entity_type: "Challan", is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(name: "VEHICLE_PLACED", entity_type: "Challan").delete_all
  end
end
