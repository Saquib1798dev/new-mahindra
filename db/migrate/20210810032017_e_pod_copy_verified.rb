class EPodCopyVerified < ActiveRecord::Migration
  def up
    EventMasterRecord.where(entity_type: 'Lr', name: 'EPOD_COPY_RECEIVED_FOR_INVOICING').map(&:destroy)
    EventMasterRecord.create!(name: 'EPOD_COPY_VERIFIED', entity_type: 'Lr', sequence_number: 90, is_selectable_from_ui: true) if EventMasterRecord.where(name: 'EPOD_COPY_VERIFIED', entity_type: 'Lr').blank?
  end

  def down
    EventMasterRecord.where(entity_type: 'Lr', name: 'EPOD_COPY_VERIFIED').map(&:destroy)
  end
end
