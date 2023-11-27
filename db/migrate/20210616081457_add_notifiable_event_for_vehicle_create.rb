class AddNotifiableEventForVehicleCreate < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Vehicle.Created').first
    nmr = NotificationMasterRecord.create!(name: 'Vehicle.Created', sequence_number: 162, category: 'Vehicle') if nmr.blank?
    emr = EventMasterRecord.where(name: 'VEHICLE_CREATED', entity_type: 'Vehicle').first
    emr.update_attributes!(notification_master_record_id: nmr.try(:id)) if emr.present?
  end

  def down
    emr = EventMasterRecord.where(name: 'VEHICLE_CREATED', entity_type: 'Vehicle').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    nmr = NotificationMasterRecord.where(name: 'Vehicle.Created').map(&:destroy)
  end
end
