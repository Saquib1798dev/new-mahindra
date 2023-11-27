class AddOperationalEventOfConsignmentToNotificationMaster < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Consignment.Operational').first
    nmr = NotificationMasterRecord.create!(name: 'Consignment.Operational', sequence_number: 159, category: 'Consignment') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Lr').first
    if emr.blank?
      EventMasterRecord.create!(name: Event::OPERATIONAL, entity_type: 'Lr', sequence_number: 159, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    else
      emr.update_attributes!(sequence_number: 159, is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    end
  end

  def down
    EventMasterRecord.where(name: Event::OPERATIONAL, entity_type: 'Lr').map(&:destroy)
    NotificationMasterRecord.where(name: 'Consignment.Operational').map(&:destroy)
  end
end
