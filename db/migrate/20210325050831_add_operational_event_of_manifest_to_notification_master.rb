class AddOperationalEventOfManifestToNotificationMaster < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Manifest.Operational').first
    nmr = NotificationMasterRecord.create!(name: 'Manifest.Operational', sequence_number: 160, category: 'Manifest') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Manifest').first
    if emr.blank?
      EventMasterRecord.create!(name: Event::OPERATIONAL, entity_type: 'Manifest', sequence_number: 160, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    else
      emr.update_attributes!(sequence_number: 160, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    end
  end

  def down
    EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Manifest').map(&:destroy)
    NotificationMasterRecord.where(name: 'Manifest.Operational').map(&:destroy)
  end
end
