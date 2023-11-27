class AddPodDispatchToCommerialForEventMasterRecord < ActiveRecord::Migration
  def self.up
  	EventMasterRecord.create!(name: 'POD_DISPATCH_TO_COMMERCIAL', entity_type: 'Challan', sequence_number: 95, is_selectable_from_ui: true)
  	EventMasterRecord.create!(name: 'POD_DISPATCH_TO_COMMERCIAL', entity_type: 'Lr', sequence_number: 130, is_selectable_from_ui: true)
  end

  def self.down
  	EventMasterRecord.where(entity_type: ['Challan', 'Lr'], name: 'POD_DISPATCH_TO_COMMERCIAL').map(&:destroy)
  end
end
