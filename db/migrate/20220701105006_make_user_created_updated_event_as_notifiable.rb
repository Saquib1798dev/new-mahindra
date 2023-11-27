class MakeUserCreatedUpdatedEventAsNotifiable < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'User.Created').first
    nmr = NotificationMasterRecord.create!(name: 'User.Created', sequence_number: 187, category: 'User') if nmr.blank?

    emr = EventMasterRecord.where(name: 'CREATED', entity_type: 'User').first
    if emr.present?
     emr.update_attributes!(notification_master_record_id: nmr.try(:id))
    else
     EventMasterRecord.create(name: 'CREATED', entity_type: 'User', notification_master_record_id: nmr.try(:id))
    end

    nmr_1 = NotificationMasterRecord.where(name: 'User.Updated').first
    nmr_1 = NotificationMasterRecord.create!(name: 'User.Updated', sequence_number: 184, category: 'User') if nmr_1.blank?

    emr_1 = EventMasterRecord.where(name: 'UPDATED', entity_type: 'User').first
   if emr_1.present?
    emr_1.update_attributes!(notification_master_record_id: nmr_1.try(:id))
   else
    EventMasterRecord.create(name: 'UPDATED', entity_type: 'User', notification_master_record_id: nmr_1.try(:id))
   end

    EventMasterRecord.create(name: 'GENERAL', entity_type: 'User') unless EventMasterRecord.where(name: 'GENERAL', entity_type: 'User').present?
  end

  def down
    emr = EventMasterRecord.where(name: 'CREATED', entity_type: 'User').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'User.Created').map(&:destroy)

    emr_1 = EventMasterRecord.where(name: 'UPDATED', entity_type: 'User').first
    emr_1.update_attributes!(notification_master_record_id: nil) if emr_1.present?
    NotificationMasterRecord.where(name: 'User.Updated').map(&:destroy)

    EventMasterRecord.where(name: 'GENERAL', entity_type: 'User').map(&:destroy) if EventMasterRecord.where(name: 'GENERAL', entity_type: 'User').present?
  end
end
