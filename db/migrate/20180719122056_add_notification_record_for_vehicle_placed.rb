class AddNotificationRecordForVehiclePlaced < ActiveRecord::Migration
  def up
  	chvp = NotificationMasterRecord.create(name: "Challan.VehiclePlaced", category: "Request", sequence_number: 135)
    EventMasterRecord.where(name: "VEHICLE_PLACED", entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, chvp.id)}
  end

  def down
  	NotificationMasterRecord.where(name: "Consignment.VehiclePlaced").delete_all
    EventMasterRecord.where(name: "VEHICLE_PLACED", entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
