class AddNotificationRecordForLrOutForDelivery < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.create(name: "Consignment.OutForDelivery", category: "Request", sequence_number: 135)
    EventMasterRecord.where(name: "OUT_FOR_DELIVERY", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)}
  end

  def down
  	NotificationMasterRecord.where(name: "Consignment.OutForDelivery").delete_all
    EventMasterRecord.where(name: "OUT_FOR_DELIVERY", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
