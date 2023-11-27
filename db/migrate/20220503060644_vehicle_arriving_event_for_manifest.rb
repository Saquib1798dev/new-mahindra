class VehicleArrivingEventForManifest < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Manifest.VehicleArriving').first
    nmr = NotificationMasterRecord.create!(name: 'Manifest.VehicleArriving', sequence_number: 177, category: 'Manifest') if nmr.blank?
    emr = EventMasterRecord.where(name: 'VEHICLE_ARRIVING', entity_type: 'Manifest').first
    EventMasterRecord.create!(name: 'VEHICLE_ARRIVING', entity_type: 'Manifest', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id)) if emr.blank?
  end

  def down
    EventMasterRecord.where(name: 'VEHICLE_ARRIVING', entity_type: 'Manifest').map(&:destroy)
    NotificationMasterRecord.where(name: 'Manifest.VehicleArriving').map(&:destroy)
  end

end
