class AddEventAcceptedRejectedVehicle < ActiveRecord::Migration
   def up
  	EventMasterRecord.create(name: "VEHICLE_ACCEPTED", entity_type: "Challan", is_selectable_from_ui: true) unless EventMasterRecord.where(name: "VEHICLE_ACCEPTED", entity_type: "Challan").present?
  	EventMasterRecord.create(name: "VEHICLE_REJECTED", entity_type: "Challan", is_selectable_from_ui: true) unless EventMasterRecord.where(name: "VEHICLE_REJECTED", entity_type: "Challan").present?
  end

  def down
  	EventMasterRecord.where(name: "VEHICLE_ACCEPTED", entity_type: "Challan").map(&:destroy)
  	EventMasterRecord.where(name: "VEHICLE_REJECTED", entity_type: "Challan").map(&:destroy)
  end
end
