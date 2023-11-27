class UpdateEmrWithNmrIdOfInvoiceSubmitEvent < ActiveRecord::Migration
  def change
  	nmr = NotificationMasterRecord.where(name: 'Invoice.Submit').last
  	emr = EventMasterRecord.where(name: Event::SUBMITTED).where(entity_type: 'Invoice').last
  	emr.update_attributes!(notification_master_record_id: nmr.id) if nmr.present? && emr.notification_master_record_id.blank?
  end
end
