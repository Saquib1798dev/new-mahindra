class AddVehicleEventsForLrAndManifest < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: 'VEHICLE_REACHED', entity_type: 'Lr', sequence_number: 45, is_selectable_from_ui: true) unless EventMasterRecord.where(entity_type: 'Lr', name: 'VEHICLE_REACHED').exists?
    EventMasterRecord.create!(name: 'VEHICLE_LEFT', entity_type: 'Lr', sequence_number: 50, is_selectable_from_ui: true) unless EventMasterRecord.where(entity_type: 'Lr', name: 'VEHICLE_LEFT').exists?
    EventMasterRecord.create!(name: 'VEHICLE_REACHED', entity_type: 'Manifest', sequence_number: 45, is_selectable_from_ui: true) unless EventMasterRecord.where(entity_type: 'Manifest', name: 'VEHICLE_REACHED').exists?
    EventMasterRecord.create!(name: 'VEHICLE_LEFT', entity_type: 'Manifest', sequence_number: 50, is_selectable_from_ui: true) unless EventMasterRecord.where(entity_type: 'Manifest', name: 'VEHICLE_LEFT').exists?
  end

  def down
  end
end
