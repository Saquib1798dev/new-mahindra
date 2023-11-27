class EventAndNotificationForDeliveryAppointmentConsignment < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.create!(name: 'Consignment.DeliveryAppointment', sequence_number: 65, category: 'Request')
    EventMasterRecord.create!(name: 'DELIVERY_APPOINTMENT', entity_type: 'Lr', sequence_number: 43, is_selectable_from_ui: false, notification_master_record_id: nmr.try(:id))
  end

  def down
    EventMasterRecord.where(name: 'DELIVERY_APPOINTMENT', entity_type: 'Lr').map(&:destroy)
    NotificationMasterRecord.where(name: 'Consignment.DeliveryAppointment').map(&:destroy)
  end
end
