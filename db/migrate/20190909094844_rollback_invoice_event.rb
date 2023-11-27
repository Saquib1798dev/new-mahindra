class RollbackInvoiceEvent < ActiveRecord::Migration
  def up
  	event = EventMasterRecord.where(name: 'GENERAL', entity_type: 'Invoice', sequence_number: 151, is_selectable_from_ui: true)
  	EventMasterRecord.where(name: 'GENERAL', entity_type: 'Invoice', sequence_number: 151, is_selectable_from_ui: true).map(&:destroy) if event.present?
  	existing_event = EventMasterRecord.where(name: 'GENERAL', entity_type: 'Invoice', sequence_number: nil, is_selectable_from_ui: false).first
    existing_event.update_attributes(is_selectable_from_ui: true) if existing_event.present?
  end

  def down
  end
end
