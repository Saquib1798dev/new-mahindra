class AddEventMasterRecordForDeliveryAttemptFailed < ActiveRecord::Migration
def up
    	nmr = NotificationMasterRecord.create(name: "Consignment.DeliveryAttemptFailed", category: "Request", sequence_number: 139)
   	  EventMasterRecord.where(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)}
  end

  def down
  	NotificationMasterRecord.where(name: "Consignment.DeliveryAttemptFailed").delete_all
    EventMasterRecord.where(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
