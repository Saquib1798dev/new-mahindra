class EventMasterRecordForManifestConfirmed < ActiveRecord::Migration
  def up
    ne = NotificationMasterRecord.where(name: "Manifest.CONFIRMED").first
    ne = NotificationMasterRecord.create(name: "Manifest.CONFIRMED", category: "Manifest", sequence_number: 138) if ne.blank?
    if ne.present?
      em = EventMasterRecord.where(name: Event::CONFIRMED, entity_type: "Manifest")
      EventMasterRecord.create(name: Event::CONFIRMED, entity_type: "Manifest", notification_master_record_id: ne.id) if em.blank?
    end
    ne = NotificationMasterRecord.where(name: "Manifest.UNCONFIRMED").first
    ne = NotificationMasterRecord.create(name: "Manifest.UNCONFIRMED", category: "Manifest", sequence_number: 138) if ne.blank?
    if ne.present?
      em = EventMasterRecord.where(name: Event::UNCONFIRMED, entity_type: "Manifest", notification_master_record_id: nil)
      EventMasterRecord.create(name: Event::UNCONFIRMED, entity_type: "Manifest", notification_master_record_id: ne.id) if em.blank?
    end  
  end

  def down
    NotificationMasterRecord.where(name: "Manifest.CONFIRMED").delete_all
    EventMasterRecord.where(name: Event::CONFIRMED, entity_type: "Manifest").delete_all
    NotificationMasterRecord.where(name: "Manifest.UNCONFIRMED").delete_all
    EventMasterRecord.where(name: Event::UNCONFIRMED, entity_type: "Manifest").delete_all
  end
end
