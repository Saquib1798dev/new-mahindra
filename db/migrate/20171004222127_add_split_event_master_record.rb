class AddSplitEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'SPLIT', entity_type: 'Lr', sequence_number: 149, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'SPLIT').where(entity_type: 'Lr').present?
  end

  def down
  	EventMasterRecord.where(name: 'SPLIT').where(entity_type: 'Lr').map(&:destroy)
  end
end
