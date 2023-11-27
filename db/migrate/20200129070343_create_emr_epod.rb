class CreateEmrEpod < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: 'EPOD_COPY_RECEIVED', entity_type: 'Lr', is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(entity_type: 'Lr', name: 'EPOD_COPY_RECEIVED').map(&:destroy)
  end
end
