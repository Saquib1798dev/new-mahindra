class CreateNotificationEventForPrepareInvoice < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.where(name: 'Invoice.Prepare').first
	nmr = NotificationMasterRecord.create!(name: 'Invoice.Prepare',sequence_number: 161, category: 'Request') if nmr.blank?
	emr = EventMasterRecord.where(name: "PREPARED", entity_type: 'Invoice').first
	if emr.blank?
		EventMasterRecord.create!(name: "PREPARED", entity_type: 'Invoice', is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
	else
		emr.update_attributes(is_selectable_from_ui: true, notification_master_record_id: nmr.try(:id))
	end
  end

  def down
  	NotificationMasterRecord.where(name: 'Invoice.Prepare').map(&:destroy)
  end
end