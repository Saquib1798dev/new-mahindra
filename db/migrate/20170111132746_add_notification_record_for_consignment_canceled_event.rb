class AddNotificationRecordForConsignmentCanceledEvent < ActiveRecord::Migration
  def self.up
    notif_record = NotificationMasterRecord.create(name: "Consignment.Canceled",
                                                    category: "Request",
                                                    sequence_number: 85)
    EventMasterRecord.where(name: "CANCELED", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, notif_record.id)}
  end

  def self.down
    NotificationMasterRecord.where(name: "Consignment.Canceled").delete_all
    EventMasterRecord.where(name: "CANCELED", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
