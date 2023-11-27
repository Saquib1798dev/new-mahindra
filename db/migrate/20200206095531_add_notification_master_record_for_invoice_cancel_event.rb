class AddNotificationMasterRecordForInvoiceCancelEvent < ActiveRecord::Migration
 def up
  	nmr = NotificationMasterRecord.where(name: "Invoice.Canceled").first
    nmr = NotificationMasterRecord.create(name: "Invoice.Canceled", category: "Request", sequence_number: 119) if nmr.blank?
    EventMasterRecord.where(name: Event::CANCELED, entity_type: "Invoice", notification_master_record_id: nil).map { |emr| emr.update_attributes!(notification_master_record_id: nmr.id)} if nmr.present?
  end

  def down
  	NotificationMasterRecord.where(name: "Invoice.Canceled").delete_all
    EventMasterRecord.where(name: Event::CANCELED, entity_type: "Invoice").map { |emr| emr.update_attributes!(notification_master_record_id: nil) }
  end
end
