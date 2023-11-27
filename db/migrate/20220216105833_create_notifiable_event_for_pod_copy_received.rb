class CreateNotifiableEventForPodCopyReceived < ActiveRecord::Migration
  def up
    lr_nmr = NotificationMasterRecord.where(name: 'Consignment.PodCopyReceived').first
    lr_nmr = NotificationMasterRecord.create!(name: 'Consignment.PodCopyReceived', category: 'Lr', sequence_number: 168) if lr_nmr.blank?
    lr_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'Lr').first
    EventMasterRecord.create!(name: Event::POD_COPY_RECEIVED, entity_type: 'Lr', is_selectable_from_ui: true, notification_master_record_id: lr_nmr&.id) unless lr_emr.present?
    lr_emr.update_attributes(notification_master_record_id: lr_nmr&.id) if lr_emr.present?

    challan_nmr = NotificationMasterRecord.where(name: 'Challan.PodCopyReceived').first
    challan_nmr = NotificationMasterRecord.create!(name: 'Challan.PodCopyReceived', category: 'Challan', sequence_number: 169) if challan_nmr.blank?
    challan_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'Challan').first
    EventMasterRecord.create!(name: Event::POD_COPY_RECEIVED, entity_type: 'Challan', is_selectable_from_ui: true, notification_master_record_id: challan_nmr&.id) unless challan_emr.present?
    challan_emr.update_attributes(notification_master_record_id: challan_nmr&.id) if challan_emr.present?

    vehicle_order_nmr = NotificationMasterRecord.where(name: 'VehicleOrder.PodCopyReceived').first
    vehicle_order_nmr = NotificationMasterRecord.create!(name: 'VehicleOrder.PodCopyReceived', category: 'VehicleOrder', sequence_number: 170) if vehicle_order_nmr.blank?
    vehicle_order_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'VehicleOrder').first
    EventMasterRecord.create!(name: Event::POD_COPY_RECEIVED, entity_type: 'VehicleOrder', is_selectable_from_ui: true, notification_master_record_id: vehicle_order_nmr&.id) unless vehicle_order_emr.present?
    vehicle_order_emr.update_attributes(notification_master_record_id: vehicle_order_nmr&.id) if vehicle_order_emr.present?


  end

  def down
    lr_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'Lr').first
    lr_emr.update_attributes(notification_master_record_id: nil) if lr_emr.present?
    NotificationMasterRecord.where(name: 'Consignment.PodCopyReceived').delete_all

    challan_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'Challan').first
    challan_emr.update_attributes(notification_master_record_id: nil) if challan_emr.present?
    NotificationMasterRecord.where(name: 'Challan.PodCopyReceived').delete_all

    vehicle_order_emr = EventMasterRecord.where(name: Event::POD_COPY_RECEIVED, entity_type: 'VehicleOrder').first
    vehicle_order_emr.update_attributes(notification_master_record_id: nil) if vehicle_order_emr.present?
    NotificationMasterRecord.where(name: 'VehicleOrder.PodCopyReceived').delete_all
  end
end
