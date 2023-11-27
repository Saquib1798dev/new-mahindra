class AddNotificationRecordForManifestDispatch < ActiveRecord::Migration
  def self.up
  	nmr = NotificationMasterRecord.create(name: "Manifest.Dispatched", category: "Request", sequence_number: 115)
    EventMasterRecord.where(name: "DISPATCHED", entity_type: "Manifest").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)}
  end

  def self.down
  	NotificationMasterRecord.where(name: "Manifest.Dispatched").delete_all
    EventMasterRecord.where(name: "DISPATCHED", entity_type: "Manifest").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
