class ProvisionHeaderNotificationMaster < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'ProvisionHeader.Uploading').first
    nmr = NotificationMasterRecord.create!(name: 'ProvisionHeader.Uploading',sequence_number: 196, category: 'ProvisionHeader') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::UPLOADING, entity_type: 'ProvisionHeader').first
    if emr.blank?
    	EventMasterRecord.create!(name: Event::UPLOADING, entity_type: 'ProvisionHeader', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    else
    	emr.update_attributes(is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    end
  end

  def down
    NotificationMasterRecord.where(name: 'ProvisionHeader.Uploading').map(&:destroy)
    EventMasterRecord.where(name: Event::UPLOADING, entity_type: 'ProvisionHeader').map(&:destroy)
  end
end
