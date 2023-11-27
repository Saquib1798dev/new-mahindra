class CreateNotifiableEventForDirectDelivery < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Consignment.DirectDelivery').first
    nmr_created = NotificationMasterRecord.create!(name: 'Consignment.DirectDelivery', category: 'Lr', sequence_number: 167) if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::DIRECT_DELIVERY, entity_type: 'Lr').first
    EventMasterRecord.create!(name: Event::DIRECT_DELIVERY, entity_type: 'Lr', is_selectable_from_ui: true, notification_master_record_id: nmr_created&.id)
  end

  def down
    EventMasterRecord.where(name: Event::DIRECT_DELIVERY, entity_type: 'Lr').delete_all
    NotificationMasterRecord.where(name: 'Consignment.DirectDelivery').delete_all
  end
end
