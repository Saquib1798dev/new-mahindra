class EventAndNotificationForPhysicalCopySubmittedInvoice < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Invoice.PhysicalCopySubmitted').first
    nmr = NotificationMasterRecord.create!(name: 'Invoice.PhysicalCopySubmitted',sequence_number: 158, category: 'Request') if nmr.blank?
    emr = EventMasterRecord.where(name: 'PHYSICAL_COPY_SUBMITTED', entity_type: 'Invoice').first
    EventMasterRecord.create!(name: 'PHYSICAL_COPY_SUBMITTED', entity_type: 'Invoice', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id)) if emr.blank?
  end

  def down
    EventMasterRecord.where(name: 'PHYSICAL_COPY_SUBMITTED', entity_type: 'Invoice').map(&:destroy)
    NotificationMasterRecord.where(name: 'Invoice.PhysicalCopySubmitted').map(&:destroy)
  end
end