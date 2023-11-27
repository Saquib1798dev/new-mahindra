class AddGeneralEventForDepsIncident < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('DepsIncident', 'GENERAL').present?
    EventMasterRecord.create!(name: 'GENERAL', entity_type: 'DepsIncident', sequence_number: nil, is_selectable_from_ui: true) 
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'DepsIncident', name: 'GENERAL').map(&:destroy)
  end
end
