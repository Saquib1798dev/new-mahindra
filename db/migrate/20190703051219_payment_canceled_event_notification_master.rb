class PaymentCanceledEventNotificationMaster < ActiveRecord::Migration
  def up
    nmr_created = NotificationMasterRecord.where(name: 'Payment.Canceled').first
    nmr_created = NotificationMasterRecord.create!(name: 'Payment.Canceled', sequence_number: 116, category: 'Payment') if nmr_created.blank?
    emr_created = EventMasterRecord.where(name: Event::CANCELED, entity_type: 'Payment').first
    EventMasterRecord.create!(name: Event::CANCELED,
			      entity_type: 'Payment',
			      sequence_number: 116,
			      is_selectable_from_ui: false,
			      notification_master_record_id: nmr_created.try(:id)) if emr_created.blank?
  end

  def down
    EventMasterRecord.where(name: Event::CANCELED, entity_type: 'Payment').delete_all
    NotificationMasterRecord.where(name: 'Payment.Canceled').delete_all
  end
end
