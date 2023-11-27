class AddNotificationMasterRecordForRtoEventMaster < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "RTO", entity_type: "Lr", is_selectable_from_ui: false) unless EventMasterRecord.where(name: "RTO", entity_type: "Lr").present?
  	unless NotificationMasterRecord.where(name: "Consignment.Rto").present?
  	  nmr = NotificationMasterRecord.create(name: "Consignment.Rto", category: "Request", sequence_number: 132)
      EventMasterRecord.where(name: "RTO", entity_type: "Lr").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)} 
    end
  end

  def down
  	EventMasterRecord.where(name: "RTO", entity_type: "Lr").delete_all
  	NotificationMasterRecord.where(name: "Consignment.Rto").delete_all
  end
end
