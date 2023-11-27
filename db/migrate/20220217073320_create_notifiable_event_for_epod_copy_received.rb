class CreateNotifiableEventForEpodCopyReceived < ActiveRecord::Migration
  def up
    lr_nmr = NotificationMasterRecord.where(name: 'Consignment.EpodCopyReceived').first
    lr_nmr = NotificationMasterRecord.create!(name: 'Consignment.EpodCopyReceived', category: 'Lr', sequence_number: 171) if lr_nmr.blank?
    lr_emr = EventMasterRecord.where(name: Event::EPOD_COPY_RECEIVED, entity_type: 'Lr').first
    EventMasterRecord.create!(name: Event::EPOD_COPY_RECEIVED, entity_type: 'Lr', is_selectable_from_ui: true, notification_master_record_id: lr_nmr&.id) unless lr_emr.present?
    lr_emr.update_attributes(notification_master_record_id: lr_nmr&.id) if lr_emr.present?
  end

  def down
    lr_emr = EventMasterRecord.where(name: Event::EPOD_COPY_RECEIVED, entity_type: 'Lr').first
    lr_emr.update_attributes(notification_master_record_id: nil) if lr_emr.present?
    NotificationMasterRecord.where(name: 'Consignment.EpodCopyReceived').delete_all
  end
end
