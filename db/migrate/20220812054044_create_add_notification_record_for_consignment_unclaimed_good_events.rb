class CreateAddNotificationRecordForConsignmentUnclaimedGoodEvents < ActiveRecord::Migration
  def self.up
    notif_record = NotificationMasterRecord.create(name: "Consignment.UnclaimedGoods",
                                                    category: "Lr",
                                                    sequence_number: 192)
    EventMasterRecord.where(name: "UNCLAIMED_GOODS", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, notif_record.id)}
  end

  def self.down
    NotificationMasterRecord.where(name: "Consignment.UnclaimedGoods").delete_all
    EventMasterRecord.where(name: "UNCLAIMED_GOODS", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
