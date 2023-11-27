class ManifestTransloadedNotifiableEvent < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Manifest.Transloaded').first
    nmr = NotificationMasterRecord.create!(name: 'Manifest.Transloaded', sequence_number: 163, category: 'Manifest') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::TRANSLOADED, entity_type: 'Manifest').first
    EventMasterRecord.create!(name: Event::TRANSLOADED, entity_type: 'Manifest', sequence_number: 210, is_selectable_from_ui: false, notification_master_record_id: nmr&.id) if emr.blank?
  end

  def down
    EventMasterRecord.where(name: 'Manifest.Transloaded', enitty_type: 'Manifest').delete_all
    NotificationMasterRecord.where(name: 'Manifest.Transloaded').delete_all
  end

end
