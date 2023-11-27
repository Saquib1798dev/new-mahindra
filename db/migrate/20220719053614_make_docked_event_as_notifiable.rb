class MakeDockedEventAsNotifiable < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Manifest.Docked').first
    nmr = NotificationMasterRecord.create!(name: 'Manifest.Docked', sequence_number: 189, category: 'Manifest') if nmr.blank?

    emr = EventMasterRecord.where(name: 'DOCKED', entity_type: 'Manifest').first
    emr.update_attributes!(notification_master_record_id: nmr.try(:id))  if emr.present?
  end

  def down
    emr = EventMasterRecord.where(name: 'DOCKED', entity_type: 'Manifest').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'Manifest.Docked').map(&:destroy)
  end
end
