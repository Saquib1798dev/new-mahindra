class AddEtaModifiedEventToManifest < ActiveRecord::Migration
  def change
    EventMasterRecord.create!(name: 'ETA_MODIFIED', entity_type: 'Manifest', is_selectable_from_ui: false, sequence_number: 30) unless EventMasterRecord.where(name: 'ETA_MODIFIED', entity_type: 'Manifest').exists?
  end
end
