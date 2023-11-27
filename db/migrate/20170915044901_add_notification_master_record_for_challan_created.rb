class AddNotificationMasterRecordForChallanCreated < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.where(name: "Challan.Created").first
    nmr = NotificationMasterRecord.create(name: "Challan.Created", category: "Request", sequence_number: 130) if nmr.blank?
    EventMasterRecord.where(name: Event::CREATED, entity_type: "Challan", notification_master_record_id: nil).map { |emr| emr.update_attributes!(notification_master_record_id: nmr.id)} if nmr.present?
  end

  def down
  	NotificationMasterRecord.where(name: "Challan.Created").delete_all
    EventMasterRecord.where(name: Event::CREATED, entity_type: "Challan").map { |emr| emr.update_attributes!(notification_master_record_id: nil) }
  end
end
