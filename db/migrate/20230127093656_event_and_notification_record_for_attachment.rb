class EventAndNotificationRecordForAttachment < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: "Attachment.Created").first
    nmr = NotificationMasterRecord.create!(name: "Attachment.Created", sequence_number: 195, category: "Attachment") unless nmr.present?
    emr = EventMasterRecord.where(name: "Created", entity_type: "Attachment").first
    EventMasterRecord.create!(name: "Created", entity_type: "Attachment", sequence_number: 1000 ,is_selectable_from_ui: false, notification_master_record_id: nmr.try(:id)) unless emr.present?
  end

  def down
    NotificationMasterRecord.where(name: "Attachment.Created").map(&:destroy)
    EventMasterRecord.where(name: "Created", entity_type: "Attachment").map(&:destroy)
  end
end
