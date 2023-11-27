class AddNewEventVehicleHalted < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Manifest.VehicleHalted').first
    nmr = NotificationMasterRecord.create!(name: 'Manifest.VehicleHalted', sequence_number: 175, category: 'Manifest') if nmr.blank?
    emr = EventMasterRecord.where(name: 'VEHICLE_HALTED', entity_type: 'Manifest').first
    EventMasterRecord.create!(name: 'VEHICLE_HALTED', entity_type: 'Manifest', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id)) if emr.blank?

    nmrc = NotificationMasterRecord.where(name: 'Challan.VehicleHalted').first
    nmrc = NotificationMasterRecord.create!(name: 'Challan.VehicleHalted', sequence_number: 176, category: 'Challan') if nmrc.blank?
    emrc = EventMasterRecord.where(name: 'VEHICLE_HALTED', entity_type: 'Challan').first
    EventMasterRecord.create!(name: 'VEHICLE_HALTED', entity_type: 'Challan', is_selectable_from_ui: true, notification_master_record_id: nmrc.try(:id)) if emrc.blank?
  end

  def down
    EventMasterRecord.where(name: 'VEHICLE_HALTED', entity_type: 'Manifest').map(&:destroy)
    NotificationMasterRecord.where(name: 'Manifest.VehicleHalted').map(&:destroy)

    EventMasterRecord.where(name: 'VEHICLE_HALTED', entity_type: 'Challan').map(&:destroy)
    NotificationMasterRecord.where(name: 'Challan.VehicleHalted').map(&:destroy)
  end
end
