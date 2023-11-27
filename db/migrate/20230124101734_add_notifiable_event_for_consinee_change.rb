class AddNotifiableEventForConsineeChange < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Consignment.ConsigneePincodeModified').first
    nmr = NotificationMasterRecord.create!(name: 'Consignment.ConsigneePincodeModified', sequence_number: 194, category: 'Lr') if nmr.blank?
    
    emr = EventMasterRecord.where(name: 'CONSIGNEE_PINCODE_MODIFIED', entity_type: 'Lr').first
    emr = EventMasterRecord.create(name: Event::CONSIGNEE_PINCODE_MODIFIED, entity_type: 'Lr', is_selectable_from_ui: true) if emr.blank?
    emr.update_attributes!(notification_master_record_id: nmr.try(:id)) if emr.present?
  end

  def down
    emr = EventMasterRecord.where(name: 'CONSIGNEE_PINCODE_MODIFIED', entity_type: 'Lr').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    nmr = NotificationMasterRecord.where(name: 'Consignment.ConsigneePincodeModified').map(&:destroy)
  end
end
