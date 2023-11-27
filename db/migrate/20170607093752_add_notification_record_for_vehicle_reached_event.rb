class AddNotificationRecordForVehicleReachedEvent < ActiveRecord::Migration
  def self.up
    nmr = NotificationMasterRecord.where(name: 'Manifest.VehicleReached').first
    nmr = NotificationMasterRecord.create!(name: "Manifest.VehicleReached", category: "Request", sequence_number: 115) if nmr.blank?
    EventMasterRecord.where(name: "VEHICLE_REACHED", entity_type: "Manifest", notification_master_record_id: nil).all.map{|emo| emo.update_attributes!(notification_master_record_id: nmr.id)} if nmr.present?
  end

  def self.down
    NotificationMasterRecord.where(name: "Manifest.VehicleReached").delete_all
    EventMasterRecord.where(name: "VEHICLE_REACHED", entity_type: "Manifest").where('notification_master_record_id is not null').all.map{|emo| emo.update_attributes!(notification_master_record_id: nil)}
  end
end
