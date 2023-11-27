class AddEventMasterRecordForChallanDelivered < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "DELIVERED", entity_type: "Challan", is_selectable_from_ui: false)
  	nmr = NotificationMasterRecord.create(name: "Challan.Delivered", category: "Challan", sequence_number: 90)
    EventMasterRecord.where(name: "DELIVERED", entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)}
  end

  def down
  	NotificationMasterRecord.where(name: "Challan.Delivered").delete_all
    EventMasterRecord.where(name: "DELIVERED", entity_type: "Challan").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
    EventMasterRecord.where(name: "DELIVERED", entity_type: "Challan").delete_all
  end
end
