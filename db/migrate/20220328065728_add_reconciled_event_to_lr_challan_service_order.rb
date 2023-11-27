class AddReconciledEventToLrChallanServiceOrder < ActiveRecord::Migration
  def up
    lr_nmr_created = NotificationMasterRecord.where(name: 'Consignment.Reconciled').first
    lr_nmr_created = NotificationMasterRecord.create!(name: 'Consignment.Reconciled', category: 'Lr', sequence_number: 170) if lr_nmr_created.blank?
    lr_emr_created = EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'Lr').first
    EventMasterRecord.create!(name: Event::RECONCILED, entity_type: 'Lr', is_selectable_from_ui: true, notification_master_record_id: lr_nmr_created&.id) if lr_emr_created.blank?

    challan_emr_created = EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'Challan').first
    EventMasterRecord.create!(name: Event::RECONCILED, entity_type: 'Challan', is_selectable_from_ui: false) if challan_emr_created.blank?

    service_order_emr_created = EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'SupplementaryServiceOrder').first
    EventMasterRecord.create!(name: Event::RECONCILED, entity_type: 'SupplementaryServiceOrder', is_selectable_from_ui: false) if service_order_emr_created.blank?
  end

  def down
    EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'Lr').delete_all
    NotificationMasterRecord.where(name: 'Consignment.Reconciled').delete_all

    EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'Challan').delete_all

    EventMasterRecord.where(name: Event::RECONCILED, entity_type: 'SupplementaryServiceOrder').delete_all
  end
end