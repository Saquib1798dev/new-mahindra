class EventAndNotificationForConfirmConsignment < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Consignment.Confirmed').first
    nmr = NotificationMasterRecord.create!(name: 'Consignment.Confirmed', sequence_number: 55, category: 'Request') if nmr.blank?
    emr = EventMasterRecord.where(name: 'CONFIRMED', entity_type: 'Lr').first
    EventMasterRecord.create!(name: 'CONFIRMED', entity_type: 'Lr', sequence_number: 15, is_selectable_from_ui: false, notification_master_record_id: nmr.try(:id)) if emr.blank?
  end

  def down
    EventMasterRecord.where(name: 'CONFIRMED', entity_type: 'Lr').map(&:destroy)
    NotificationMasterRecord.where(name: 'Consignment.Confirmed').map(&:destroy)
  end
end
