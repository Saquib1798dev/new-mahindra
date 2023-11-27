class MakeCustomerVendorHoldEventAsNotifiable < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Vendor.Hold').first
    nmr = NotificationMasterRecord.create!(name: 'Vendor.Hold', sequence_number: 183, category: 'Vendor') if nmr.blank?

    emr = EventMasterRecord.where(name: 'Hold', entity_type: 'Vendor').first
    emr.update_attributes!(notification_master_record_id: nmr.try(:id))  if emr.present?

    nmr_1 = NotificationMasterRecord.where(name: 'Vendor.ReleasedFromHold').first
    nmr_1 = NotificationMasterRecord.create!(name: 'Vendor.ReleasedFromHold', sequence_number: 184, category: 'Vendor') if nmr_1.blank?

    emr_1 = EventMasterRecord.where(name: 'RELEASED_FROM_HOLD', entity_type: 'ServiceProvider').first
    emr_1.update_attributes!(notification_master_record_id: nmr_1.try(:id))  if emr_1.present?

    nmr_2 = NotificationMasterRecord.where(name: 'Customer.Hold').first
    nmr_2 = NotificationMasterRecord.create!(name: 'Customer.Hold', sequence_number: 183, category: 'Customer') if nmr_2.blank?

    emr_2 = EventMasterRecord.where(name: 'Hold', entity_type: 'Customer').first
    emr_2.update_attributes!(notification_master_record_id: nmr_2.try(:id))  if emr_2.present?

    nmr_3 = NotificationMasterRecord.where(name: 'Customer.ReleasedFromHold').first
    nmr_3 = NotificationMasterRecord.create!(name: 'Customer.ReleasedFromHold', sequence_number: 184, category: 'Vendor') if nmr_3.blank?

    emr_3 = EventMasterRecord.where(name: 'RELEASED_FROM_HOLD', entity_type: 'Shipper').first
    emr_3.update_attributes!(notification_master_record_id: nmr_3.try(:id))  if emr_3.present?
  end

  def down
    emr = EventMasterRecord.where(name: 'Hold', entity_type: 'Vendor').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'Vendor.Hold').map(&:destroy)

    emr_1 = EventMasterRecord.where(name: 'RELEASED_FROM_HOLD', entity_type: 'ServiceProvider').first
    emr_1.update_attributes!(notification_master_record_id: nil) if emr_1.present?
    NotificationMasterRecord.where(name: 'Vendor.ReleasedFromHold').map(&:destroy)

    emr_2 = EventMasterRecord.where(name: 'Hold', entity_type: 'Customer').first
    emr_2.update_attributes!(notification_master_record_id: nil) if emr_2.present?
    NotificationMasterRecord.where(name: 'Customer.Hold').map(&:destroy)

    emr_3 = EventMasterRecord.where(name: 'RELEASED_FROM_HOLD', entity_type: 'Shipper').first
    emr_3.update_attributes!(notification_master_record_id: nil) if emr_3.present?
    NotificationMasterRecord.where(name: 'Customer.ReleasedFromHold').map(&:destroy)
  end
end
