class ManifestEventNotificationMaster < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Manifest.Created').first
    nmr_created = NotificationMasterRecord.create!(name: 'Manifest.Created', sequence_number: 200 , category: 'Manifest') if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Manifest').first
    if emr_created.blank?
      EventMasterRecord.create!(name: Event::CREATED, entity_type: 'Manifest', sequence_number: 200, is_selectable_from_ui: false, notification_master_record_id: nmr_created&.id)
    else
      emr_created.update_attributes(is_selectable_from_ui: true, notification_master_record_id: nmr_created.try(:id))
    end
  end

  def down
    EventMasterRecord.where(name: Event::CREATED, entity_type: 'Manifest').delete_all
    NotificationMasterRecord.where(name: 'Manifest.Created').delete_all
  end
end
