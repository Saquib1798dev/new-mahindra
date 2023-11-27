class AddGeneralEventForBatchHeader < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('BatchHeader', 'GENERAL').present?
      EventMasterRecord.create!(name: 'GENERAL', entity_type: 'BatchHeader', sequence_number: 210, is_selectable_from_ui: true) 
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'BatchHeader', name: 'GENERAL').map(&:destroy)
  end
end
