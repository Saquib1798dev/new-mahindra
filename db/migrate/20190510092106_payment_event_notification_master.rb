class PaymentEventNotificationMaster < ActiveRecord::Migration
  def up 
    nmr_created = NotificationMasterRecord.where(name: 'Payment.Created').first
    nmr_created = NotificationMasterRecord.create!(name: 'Payment.Created', sequence_number: 10 , category: 'Payment') if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Payment').first
    EventMasterRecord.create!(name: Event::CREATED, entity_type: 'Payment', sequence_number: 10, is_selectable_from_ui: false, notification_master_record_id: nmr_created&.id) if emr_created.blank?
    nmr_updated = NotificationMasterRecord.where(name: 'Payment.Updated').first
    nmr_updated = NotificationMasterRecord.create!(name: 'Payment.Updated', sequence_number: 20, category: 'Payment') if nmr_updated.blank?
    emr_updated = EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Payment').first
    EventMasterRecord.create!(name: Event::UPDATED, entity_type: 'Payment', sequence_number: 20, is_selectable_from_ui: false, notification_master_record_id: nmr_updated&.id) if emr_updated.blank?
  end

  def down
    EventMasterRecord.where(name: Event::CREATED, entity_type: 'Payment').delete_all
    EventMasterRecord.where(name: Event::UPDATED, entity_type: 'Payment').delete_all
    NotificationMasterRecord.where(name: 'Payment.Created').delete_all
    NotificationMasterRecord.where(name: 'Payment.Updated').delete_all
  end
end
