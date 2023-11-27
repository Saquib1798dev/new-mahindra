class AddNotificableEventForVehicleAvailabilityCheckinReject < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Vehicle.rejected').first
    nmr = NotificationMasterRecord.create!(name: 'Vehicle.rejected', sequence_number: 167, category: 'Vehicle') if nmr.blank?
    
    emr = EventMasterRecord.where(name: 'REJECTED', entity_type: 'Vehicle').first
    emr = EventMasterRecord.create(name: Event::REJECTED, entity_type: "Vehicle", is_selectable_from_ui: false) if emr.blank?
    emr.update_attributes!(notification_master_record_id: nmr.try(:id)) if emr.present?
  end

  def down
    emr = EventMasterRecord.where(name: 'REJECTED', entity_type: 'Vehicle').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    nmr = NotificationMasterRecord.where(name: 'Vehicle.rejected').map(&:destroy)
  end
end
