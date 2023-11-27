class AddUgdAndLgdEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'UNCLAIMED_GOODS', entity_type: 'Lr', sequence_number: 145, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'UNCLAIMED_GOODS').where(entity_type: 'Lr').present?
  	EventMasterRecord.create!(name: 'LOST_GOODS', entity_type: 'Lr', sequence_number: 146, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'LOST_GOODS').where(entity_type: 'Lr').present?
  	EventMasterRecord.create!(name: 'UNCLAIMED_GOODS', entity_type: 'Challan', sequence_number: 145, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'UNCLAIMED_GOODS').where(entity_type: 'Challan').present?
  	EventMasterRecord.create!(name: 'LOST_GOODS', entity_type: 'Challan', sequence_number: 146, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'LOST_GOODS').where(entity_type: 'Challan').present?
  end

  def down
  	EventMasterRecord.where(name: 'UNCLAIMED_GOODS').where(entity_type: 'Lr').map(&:destroy)
  	EventMasterRecord.where(name: 'LOST_GOODS').where(entity_type: 'Lr').map(&:destroy)
  	EventMasterRecord.where(name: 'UNCLAIMED_GOODS').where(entity_type: 'Challan').map(&:destroy)
  	EventMasterRecord.where(name: 'LOST_GOODS').where(entity_type: 'Challan').map(&:destroy)
  end
end