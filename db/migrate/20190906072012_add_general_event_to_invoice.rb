class AddGeneralEventToInvoice < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'GENERAL', entity_type: 'Invoice', sequence_number: 151, is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(entity_type: 'Invoice', name: 'GENERAL').map(&:destroy)
  end
end
