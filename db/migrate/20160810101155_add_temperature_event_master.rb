class AddTemperatureEventMaster < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: 'TEMPERATURE', entity_type: 'Lr', sequence_number: 53, is_selectable_from_ui: true)
  end

  def down
  end
end
