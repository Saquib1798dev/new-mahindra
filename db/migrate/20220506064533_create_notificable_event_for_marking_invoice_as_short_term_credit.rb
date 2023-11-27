class CreateNotificableEventForMarkingInvoiceAsShortTermCredit < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Invoice.ShortTermCredit').first
    nmr = NotificationMasterRecord.create!(name: 'Invoice.ShortTermCredit', sequence_number: 129, category: 'Request') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::SHORT_TERM_CREDIT, entity_type: 'Invoice').first
    EventMasterRecord.create!(name: Event::SHORT_TERM_CREDIT, entity_type: 'Invoice', is_selectable_from_ui: false, notification_master_record_id: nmr.try(:id)) if emr.blank?
  end

  def down
    EventMasterRecord.where(name: Event::SHORT_TERM_CREDIT, entity_type: 'Invoice').map(&:destroy)
    NotificationMasterRecord.where(name: 'Invoice.ShortTermCredit').map(&:destroy)
  end
end
