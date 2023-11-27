class AddUpdatedEventToProvisionDetails < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('ProvisionDetail', Event::UPDATED).present?
      EventMasterRecord.create!(name: Event::UPDATED, entity_type: 'ProvisionDetail', sequence_number: 219, is_selectable_from_ui: true) 
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'ProvisionDetail', name: Event::UPDATED).map(&:destroy)
  end
end
