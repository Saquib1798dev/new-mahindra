class FacilityEventNotificationMaster < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Facility.Created').first
    nmr_created = NotificationMasterRecord.create!(name: 'Facility.Created', sequence_number: 180 , category: 'Facility') if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Facility').first
    EventMasterRecord.create!(name: Event::CREATED, entity_type: 'Facility', sequence_number: 180, is_selectable_from_ui: false, notification_master_record_id: nmr_created&.id) if emr_created.blank?
    nmr_updated = NotificationMasterRecord.where(name: 'Facility.Updated').first
    nmr_updated = NotificationMasterRecord.create!(name: 'Facility.Updated', sequence_number: 190, category: 'Facility') if nmr_updated.blank?
    emr_updated = EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Facility').first
    EventMasterRecord.create!(name: Event::UPDATED, entity_type: 'Facility', sequence_number: 190, is_selectable_from_ui: false, notification_master_record_id: nmr_updated&.id) if emr_updated.blank?
  end

  def down
    EventMasterRecord.where(name: Event::CREATED, entity_type: 'Facility').delete_all
    EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Facility').delete_all
    NotificationMasterRecord.where(name: 'Facility.Created').delete_all
    NotificationMasterRecord.where(name: 'Facility.Updated').delete_all
  end
end
