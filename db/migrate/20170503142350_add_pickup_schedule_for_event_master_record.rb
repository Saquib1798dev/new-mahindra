class AddPickupScheduleForEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'SCHEDULE_PICKUP', entity_type: 'Lr', sequence_number: 20, is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(entity_type: 'Lr', name: 'SCHEDULE_PICKUP').map(&:destroy)
  end
end
