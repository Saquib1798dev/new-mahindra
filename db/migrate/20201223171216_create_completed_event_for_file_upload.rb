class CreateCompletedEventForFileUpload < ActiveRecord::Migration
   def up
    ce = EventMasterRecord.where(name: "COMPLETED", entity_type: "FileUpload", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "COMPLETED", entity_type: "FileUpload", is_selectable_from_ui: false) if ce.blank?
  	ne = NotificationMasterRecord.where(name: "FileUpload.Completed").first
  	ne = NotificationMasterRecord.create(name: "FileUpload.Completed", category: "FileUpload",  sequence_number: 158) if ne.blank?
  	EventMasterRecord.where(name: "COMPLETED", entity_type: "FileUpload", notification_master_record_id: nil).map { |emr| emr.update_attributes!(notification_master_record_id: ne.id)} if ne.present?
  end

  def down
  	NotificationMasterRecord.where(name: "FileUpload.Completed").delete_all
    EventMasterRecord.where(name: "COMPLETED", entity_type: "FileUpload").map { |emr| emr.update_attributes!(notification_master_record_id: nil) }
    EventMasterRecord.where(name: "COMPLETED", entity_type: "FileUpload", is_selectable_from_ui: false).delete_all
  end
end
