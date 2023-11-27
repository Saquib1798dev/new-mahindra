class UpdateCompanyEventNotificationMaster < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Company.Created').first
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Company').first
    emr_created.update_attribute(:notification_master_record_id, nmr_created&.id) if emr_created.present? && nmr_created.present?
  end

  def down
    emr_created = EventMasterRecord.where(name: Event::CREATED, entity_type: 'Company').first
    emr_created.update_attribute(:notification_master_record_id, nil) if emr_created.present?  
  end
end
