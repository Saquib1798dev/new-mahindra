class AddEventTypesForInvoice < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: Event::APPROVED, entity_type: 'Invoice', sequence_number: 60, is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::APPROVED, entity_type: 'Invoice').present?
    EventMasterRecord.create!(name: Event::REJECTED, entity_type: 'Invoice', sequence_number: 70, is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::REJECTED, entity_type: 'Invoice').present?
  end

  def down
    EventMasterRecord.where(name: Event::APPROVED, entity_type: 'Invoice').map(&:destroy)
    EventMasterRecord.where(name: Event::REJECTED, entity_type: 'Invoice').map(&:destroy)
  end
end
