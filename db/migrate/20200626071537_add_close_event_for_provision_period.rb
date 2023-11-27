class AddCloseEventForProvisionPeriod < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('ProvisionPeriod', 'CLOSED').present?
      EventMasterRecord.create!(name: 'CLOSED', entity_type: 'ProvisionPeriod', sequence_number: 100, is_selectable_from_ui: false)
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'ProvisionPeriod', name: 'CLOSED').map(&:destroy)
  end
end
