class AddVehicleArrivingEventForChallan < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Challan.VehicleArriving').first
    nmr_created = NotificationMasterRecord.create!(name: 'Challan.VehicleArriving', category: 'Challan', sequence_number: 168) if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::VEHICLE_ARRIVING, entity_type: 'Challan').first
    EventMasterRecord.create!(name: Event::VEHICLE_ARRIVING, entity_type: 'Challan', is_selectable_from_ui: true, notification_master_record_id: nmr_created&.id) if emr_created.blank?
  end

  def down
    EventMasterRecord.where(name: Event::VEHICLE_ARRIVING, entity_type: 'Challan').delete_all
    NotificationMasterRecord.where(name: 'Challan.VehicleArriving').delete_all
  end
end
