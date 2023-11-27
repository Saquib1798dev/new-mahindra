class CompanyEventNotificationMaster < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Company.Created').first
    nmr_created = NotificationMasterRecord.create!(name: 'Company.Created', sequence_number: 180 , category: 'Company') if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Company').first
    EventMasterRecord.create!(name: Event::CREATED, entity_type: 'Company', sequence_number: 180, is_selectable_from_ui: false, notification_master_record_id: nmr_created&.id) if emr_created.blank?
    nmr_updated = NotificationMasterRecord.where(name: 'Company.Updated').first
    nmr_updated = NotificationMasterRecord.create!(name: 'Company.Updated', sequence_number: 190, category: 'Company') if nmr_updated.blank?
    emr_updated = EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Company').first
    EventMasterRecord.create!(name: Event::UPDATED, entity_type: 'Company', sequence_number: 190, is_selectable_from_ui: false, notification_master_record_id: nmr_updated&.id) if emr_updated.blank?
  end

  def down
    EventMasterRecord.where(name: Event::CREATED, entity_type: 'Company').delete_all
    EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Company').delete_all
    NotificationMasterRecord.where(name: 'Company.Created').delete_all
    NotificationMasterRecord.where(name: 'Company.Updated').delete_all
  end
end