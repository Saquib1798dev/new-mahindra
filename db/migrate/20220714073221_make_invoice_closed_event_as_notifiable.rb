class MakeInvoiceClosedEventAsNotifiable < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Invoice.Closed').first
    nmr = NotificationMasterRecord.create!(name: 'Invoice.Closed', sequence_number: 189, category: 'Invoice') if nmr.blank?

    emr = EventMasterRecord.where(name: 'CLOSED', entity_type: 'Invoice').first
     if emr.present?
       emr.update_attributes!(notification_master_record_id: nmr.try(:id))
     else
       EventMasterRecord.create!(name: 'CLOSED', entity_type: 'Invoice', notification_master_record_id: nmr.try(:id))
     end
  end

  def down
    emr = EventMasterRecord.where(name: 'CLOSED', entity_type: 'Invoice').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'Invoice.Closed').map(&:destroy)
  end
end
