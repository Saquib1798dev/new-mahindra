class AddNoNewUpdatesEvents < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: 'NO_NEW_UPDATE', entity_type: 'Lr', is_selectable_from_ui: true, sequence_number: 40) unless EventMasterRecord.where(name: 'NO_NEW_UPDATE', entity_type: 'Lr').exists?
    EventMasterRecord.create!(name: 'NO_NEW_UPDATE', entity_type: 'Manifest', is_selectable_from_ui: true, sequence_number: 40) unless EventMasterRecord.where(name: 'NO_NEW_UPDATE', entity_type: 'Manifest').exists?
    EventMasterRecord.create!(name: 'NO_NEW_UPDATE', entity_type: 'Challan', is_selectable_from_ui: true, sequence_number: 40) unless EventMasterRecord.where(name: 'NO_NEW_UPDATE', entity_type: 'Challan').exists?
  end

  def down
  end
end
