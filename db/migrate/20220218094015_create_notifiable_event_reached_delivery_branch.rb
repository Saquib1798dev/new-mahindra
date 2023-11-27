class CreateNotifiableEventReachedDeliveryBranch < ActiveRecord::Migration
   def up
    nmr_created = NotificationMasterRecord.where(name: 'Consignment.ReachedDeliveryBranch').first
    nmr_created = NotificationMasterRecord.create!(name: 'Consignment.ReachedDeliveryBranch', category: 'Lr', sequence_number: 168) if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::REACHED_DELIVERY_BRANCH, entity_type: 'Lr').first
    EventMasterRecord.create!(name: Event::REACHED_DELIVERY_BRANCH, entity_type: 'Lr', is_selectable_from_ui: true, notification_master_record_id: nmr_created&.id)
  end

  def down
    EventMasterRecord.where(name: Event::REACHED_DELIVERY_BRANCH, entity_type: 'Lr').delete_all
    NotificationMasterRecord.where(name: 'Consignment.ReachedDeliveryBranch').delete_all
  end
end
