class CreateNotificationEventForReviseInvoiceEvent < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Invoice.Revise').first
    nmr = NotificationMasterRecord.create!(name: 'Invoice.Revise',sequence_number: 160, category: 'Request') if nmr.blank?
    emr = EventMasterRecord.where(name: Event::REVISE, entity_type: 'Invoice').first
    if emr.blank?
    	EventMasterRecord.create!(name: Event::REVISE, entity_type: 'Invoice', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    else
    	emr.update_attributes(is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
    end
  end

  def down
    NotificationMasterRecord.where(name: 'Invoice.Revise').map(&:destroy)
  end
end
