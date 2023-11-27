class EventMasterRecordsForVehicleOrder < ActiveRecord::Migration
  
  def up
    event_types = ["GENERAL",  "DISPATCHED",  "CREATED",  "DELIVERY_FEEDBACK",  "ETA_MODIFIED",  "POD_COPY_RECEIVED",  "VEHICLE_REACHED",
                   "VEHICLE_LEFT",  "POD_COPY_RECEIVED_FOR_INVOICING",  "EMPTY_TRUCK_REJECTION",  "TRUCK_NO_SHOW",  "CANCELED",  "IN_TRANSIT",
                   "NO_TRACE",  "POD_DISPATCH_TO_COMMERCIAL",  "DELIVERY_ATTEMPT_FAILED",  "DELIVERED_WITH_EXCEPTION",  "REVISION",  "APPROVED",
                   "REJECTED",  "NO_NEW_UPDATE",  "UNCLAIMED_GOODS",  "LOST_GOODS",  "RTO",  "REQUEST_RTO",  "VEHICLE_PLACED"]
    event_types.each do |et|
      emr = EventMasterRecord.where(name: et, entity_type: "VehicleOrder")
      next if emr.present?
      EventMasterRecord.create(name: et, entity_type: "VehicleOrder")
    end
  end

  def down
    event_types = ["GENERAL",  "DISPATCHED",  "CREATED",  "DELIVERY_FEEDBACK",  "ETA_MODIFIED",  "POD_COPY_RECEIVED",  "VEHICLE_REACHED",
                   "VEHICLE_LEFT",  "POD_COPY_RECEIVED_FOR_INVOICING",  "EMPTY_TRUCK_REJECTION",  "TRUCK_NO_SHOW",  "CANCELED",  "IN_TRANSIT",
                   "NO_TRACE",  "POD_DISPATCH_TO_COMMERCIAL",  "DELIVERY_ATTEMPT_FAILED",  "DELIVERED_WITH_EXCEPTION",  "REVISION",  "APPROVED",
                   "REJECTED",  "NO_NEW_UPDATE",  "UNCLAIMED_GOODS",  "LOST_GOODS",  "RTO",  "REQUEST_RTO",  "VEHICLE_PLACED"]
    event_types.each do |et|
      EventMasterRecord.where(name: et, entity_type: "VehicleOrder").map(&:destroy)
    end
  end
end
