class AddNewCompletedEventForPayment < ActiveRecord::Migration
  def up
    emr = EventMasterRecord.where(name: 'COMPLETED', entity_type: 'Payment').last
    EventMasterRecord.create!(name: 'COMPLETED', entity_type: 'Payment', is_selectable_from_ui: false) if emr.blank?
  end

  def down
    EventMasterRecord.create!(name: 'COMPLETED', entity_type: 'Payment').map(&:destroy)
  end
end
