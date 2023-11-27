class AddRtoAndRequestRtoEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'RTO', entity_type: 'Lr', sequence_number: 147, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'RTO').where(entity_type: 'Lr').present?
  	EventMasterRecord.create!(name: 'REQUEST_RTO', entity_type: 'Lr', sequence_number: 148, is_selectable_from_ui: true) unless EventMasterRecord.where(name: 'REQUEST_RTO').where(entity_type: 'Lr').present?
  	EventMasterRecord.create!(name: 'RTO', entity_type: 'Challan', sequence_number: 147, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'RTO').where(entity_type: 'Challan').present?
  	EventMasterRecord.create!(name: 'REQUEST_RTO', entity_type: 'Challan', sequence_number: 148, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'REQUEST_RTO').where(entity_type: 'Challan').present?
  end

  def down
  	EventMasterRecord.where(name: 'RTO').where(entity_type: 'Lr').map(&:destroy)
  	EventMasterRecord.where(name: 'REQUEST_RTO').where(entity_type: 'Lr').map(&:destroy)
  	EventMasterRecord.where(name: 'RTO').where(entity_type: 'Challan').map(&:destroy)
  	EventMasterRecord.where(name: 'REQUEST_RTO').where(entity_type: 'Challan').map(&:destroy)
  end
end
