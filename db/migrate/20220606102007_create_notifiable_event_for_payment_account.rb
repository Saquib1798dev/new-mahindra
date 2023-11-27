class CreateNotifiableEventForPaymentAccount < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'PaymentAccount.Created').first
    nmr = NotificationMasterRecord.create!(name: 'PaymentAccount.Created', sequence_number: 179, category: 'PaymentAccount') if nmr.blank?

    emr = EventMasterRecord.where(name: 'PAYMENT_ACCOUNT_CREATED', entity_type: 'PaymentAccount').first
     if emr.present?
       emr.update_attributes!(notification_master_record_id: nmr.try(:id))
     else
       EventMasterRecord.create!(name: 'PAYMENT_ACCOUNT_CREATED', entity_type: 'PaymentAccount', notification_master_record_id: nmr.try(:id))
     end

    nmr_1 = NotificationMasterRecord.where(name: 'PaymentAccount.Modified').first
    nmr_1 = NotificationMasterRecord.create!(name: 'PaymentAccount.Modified', sequence_number: 179, category: 'PaymentAccount') if nmr_1.blank?

    emr_1 = EventMasterRecord.where(name: 'PAYMENT_ACCOUNT_MODIFIED', entity_type: 'PaymentAccount').first
     if emr_1.present?
       emr_1.update_attributes!(notification_master_record_id: nmr.try(:id))
     else
       EventMasterRecord.create!(name: 'PAYMENT_ACCOUNT_MODIFIED', entity_type: 'PaymentAccount', notification_master_record_id: nmr_1.try(:id))
     end
  end

  def down
    emr = EventMasterRecord.where(name: 'PAYMENT_ACCOUNT_CREATED', entity_type: 'PaymentAccount').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'PaymentAccount.Created').map(&:destroy)

    emr_1 = EventMasterRecord.where(name: 'PAYMENT_ACCOUNT_MODIFIED', entity_type: 'PaymentAccount').first
    emr_1.update_attributes!(notification_master_record_id: nil) if emr_1.present?
    NotificationMasterRecord.where(name: 'PaymentAccount.Modified').map(&:destroy)
  end
end
