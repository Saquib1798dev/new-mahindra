class AddGeneralEventForProvisionDetail < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('ProvisionDetail', Event::GENERAL).present?
      EventMasterRecord.create!(name: 'GENERAL', entity_type: 'ProvisionDetail', sequence_number: 211, is_selectable_from_ui: true) 
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'ProvisionDetail', name: 'GENERAL').map(&:destroy)
  end
end
