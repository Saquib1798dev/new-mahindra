class AddCloseEventForTrip < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('Manifest', 'CLOSED').present?
      EventMasterRecord.create!(name: 'CLOSED', entity_type: 'Manifest', sequence_number: nil, is_selectable_from_ui: false)
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'Manifest', name: 'CLOSED').map(&:destroy)
  end
end
