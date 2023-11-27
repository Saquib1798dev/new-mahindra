class AddNotificationEventForTrip < ActiveRecord::Migration
  def up
  	ne = NotificationMasterRecord.where(name: "Manifest.Closed").first
  	ne = NotificationMasterRecord.create(name: "Manifest.Closed", category: "Manifest", sequence_number: 138) if ne.blank?
  	EventMasterRecord.where(name: Event::CLOSED, entity_type: "Manifest", notification_master_record_id: nil).map { |emr| emr.update_attributes!(notification_master_record_id: ne.id)} if ne.present?
  end

  def down
  	NotificationMasterRecord.where(name: "Manifest.Closed").delete_all
    EventMasterRecord.where(name: Event::CLOSED, entity_type: "Manifest").map { |emr| emr.update_attributes!(notification_master_record_id: nil) }
  end
end
