class AddGeneralEventForPaymentAccount < ActiveRecord::Migration
  def up
    emr = EventMasterRecord.where(name: 'GENERAL', entity_type: 'PaymentAccount').first
    EventMasterRecord.create!(name: 'GENERAL', entity_type: 'PaymentAccount') unless emr.present?
  end

  def down
    EventMasterRecord.where(name: 'GENERAL', entity_type: 'PaymentAccount').map(&:destroy)
  end
end
