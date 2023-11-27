class AddSkipManifestStopEvent < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('Manifest', 'SKIP_MANIFEST_STOP').present?
      EventMasterRecord.create!(name: 'SKIP_MANIFEST_STOP', entity_type: 'Manifest', sequence_number: 110, is_selectable_from_ui: true)
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'Manifest', name: 'SKIP_MANIFEST_STOP').map(&:destroy)
  end
end
