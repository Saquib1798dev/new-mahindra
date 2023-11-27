class AddOperationalEventOfChallanToNotificationMaster < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Challan.Operational').first
    nmr = NotificationMasterRecord.create!(name: 'Challan.Operational', sequence_number: 161, category: 'Challan') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Challan').first
    if emr.blank?
      EventMasterRecord.create!(name: Event::OPERATIONAL, entity_type: 'Challan', sequence_number: 161, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    else
      emr.update_attributes!(sequence_number: 161, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    end
  end

  def down
    EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Challan').map(&:destroy)
    NotificationMasterRecord.where(name: 'Challan.Operational').map(&:destroy)
  end
end
