class CreateAddNotificationRecordForConsignmentLostGoodEvents < ActiveRecord::Migration
  def self.up
    notif_record = NotificationMasterRecord.create(name: "Consignment.LostGoods",
                                                    category: "Lr",
                                                    sequence_number: 191)
    EventMasterRecord.where(name: "LOST_GOODS", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, notif_record.id)}
  end

  def self.down
    NotificationMasterRecord.where(name: "Consignment.LostGoods").delete_all
    EventMasterRecord.where(name: "LOST_GOODS", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
