class AddEventMasterRecordForConsignmentsCreated < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "CONSIGNMENTS_CREATED", entity_type: "Request", is_selectable_from_ui: false) unless EventMasterRecord.where(name: "CONSIGNMENTS_CREATED", entity_type: "Request").present?
  	unless NotificationMasterRecord.where(name: "Request.ConsignmentsCreated").present?
  	  nmr = NotificationMasterRecord.create(name: "Request.ConsignmentsCreated", category: "Request", sequence_number: 135)
      EventMasterRecord.where(name: "CONSIGNMENTS_CREATED", entity_type: "Request").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)} 
    end
  end

  def down
  	EventMasterRecord.where(name: "CONSIGNMENTS_CREATED", entity_type: "Request").delete_all
  	NotificationMasterRecord.where(name: "Request.ConsignmentsCreated").delete_all
  end
end
