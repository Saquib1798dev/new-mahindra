class AddNotificationMasterRecordForInvoiceSubmitEvent < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.where(name: "Invoice.Submit").first
    nmr = NotificationMasterRecord.create(name: "Invoice.Submit", category: "Request", sequence_number: 119) if nmr.blank?
    EventMasterRecord.where(name: Event::SUBMITTED, entity_type: "Invoice", notification_master_record_id: nil).map { |emr| emr.update_attributes!(notification_master_record_id: nmr.id)} if nmr.present?
  end

  def down
  	NotificationMasterRecord.where(name: "Invoice.Submit").delete_all
    EventMasterRecord.where(name: Event::SUBMITTED, entity_type: "Invoice").map { |emr| emr.update_attributes!(notification_master_record_id: nil) }
  end
end