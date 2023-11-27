class AddPodSubmittedEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'POD_SUBMITTED', entity_type: 'Invoice', sequence_number: 150, is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(entity_type: 'Invoice', name: 'POD_SUBMITTED').map(&:destroy)
  end
end
