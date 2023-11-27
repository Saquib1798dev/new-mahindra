class EventTypeCleanup < ActiveRecord::Migration
  def up
    EventMasterRecord.where(name: ['COMPLIANCE_CHECKING_STOP', 'DOCUMENTATION_COMPLETE', 'IN_TRANSIT', 'POSTPONED', 'PREPONED', 'REACHED_DESTINATION', 'READY_FOR_PICKUP', 'UNLOADED', 'VEHICLE_ARRIVED']).map(&:destroy)
    EventMasterRecord.where(name: ['EMPTY_TRUCK_REJECTION', 'TRUCK_NO_SHOW']).where(entity_type: ['Lr', 'Manifest']).map(&:destroy)
    EventMasterRecord.where(name: ['HOLD', 'RELEASED_FROM_HOLD']).where(entity_type: 'Quote').map(&:destroy)

    EventMasterRecord.where(name: 'SKIP_MANIFEST_STOP').where(entity_type: 'Manifest').map { |em| em.sequence_number = 110; em.save! }
    EventMasterRecord.where(name: 'HOLD').where(entity_type: 'Lr').map { |em| em.sequence_number = 220; em.save! }
    EventMasterRecord.where(name: 'RELEASED_FROM_HOLD').where(entity_type: 'Lr').map { |em| em.sequence_number = 230; em.save! }

    EventMasterRecord.where(entity_type: 'Challan').where(name: ['CREATED', 'DISPATCHED']).update_all(is_selectable_from_ui: false)
    EventMasterRecord.where(entity_type: ['Lr', 'Manifest']).where(name: 'DISPATCHED').update_all(is_selectable_from_ui: false)
    EventMasterRecord.where(name: 'DELIVERED_WITH_EXCEPTION').update_all(is_selectable_from_ui: false)

    EventMasterRecord.create!(name: 'CANCELED', entity_type: 'Lr', sequence_number: 55, is_selectable_from_ui: false)
    EventMasterRecord.create!(name: 'DELIVERY_FEEDBACK', entity_type: 'Challan', sequence_number: 55, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'ETA_MODIFIED', entity_type: 'Challan', sequence_number: 35, is_selectable_from_ui: false)
    EventMasterRecord.create!(name: 'POD_COPY_RECEIVED', entity_type: 'Challan', sequence_number: 60, is_selectable_from_ui: true)

    EventMasterRecord.create!(name: 'VEHICLE_REACHED', entity_type: 'Challan', sequence_number: 70, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'VEHICLE_LEFT', entity_type: 'Challan', sequence_number: 80, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'POD_COPY_RECEIVED_FOR_INVOICING', entity_type: 'Challan', sequence_number: 90, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'EMPTY_TRUCK_REJECTION', entity_type: 'Challan', sequence_number: 100, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'TRUCK_NO_SHOW', entity_type: 'Challan', sequence_number: 110, is_selectable_from_ui: true)

    EventMasterRecord.create!(name: 'POD_COPY_RECEIVED_FOR_INVOICING', entity_type: 'Lr', sequence_number: 125, is_selectable_from_ui: true)
    EventMasterRecord.create!(name: 'SERVICE_CHANGE', entity_type: 'Lr', sequence_number: 90, is_selectable_from_ui: false)
    EventMasterRecord.create!(name: 'CONTENT_CHANGE', entity_type: 'Lr', sequence_number: 100, is_selectable_from_ui: false)
    EventMasterRecord.create!(name: 'WEIGHT_CHANGE', entity_type: 'Lr', sequence_number: 110, is_selectable_from_ui: false)
  end

  def down
    EventMasterRecord.where(entity_type: 'Challan', name: ['DELIVERY_FEEDBACK', 'ETA_MODIFIED', 'POD_COPY_RECEIVED', 'VEHICLE_REACHED', 'VEHICLE_LEFT', 'POD_COPY_RECEIVED_FOR_INVOICING', 'EMPTY_TRUCK_REJECTION', 'TRUCK_NO_SHOW']).map(&:destroy)
    EventMasterRecord.where(entity_type: 'Lr', name: ['CANCELED', 'POD_COPY_RECEIVED_FOR_INVOICING', 'SERVICE_CHANGE', 'CONTENT_CHANGE', 'WEIGHT_CHANGE']).map(&:destroy)
  end
end
