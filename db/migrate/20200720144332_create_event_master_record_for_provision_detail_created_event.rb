class CreateEventMasterRecordForProvisionDetailCreatedEvent < ActiveRecord::Migration
  def up
    unless EventMasterRecord.find_by_entity_type_and_name('ProvisionDetail', Event::CREATED).present?
      EventMasterRecord.create!(name: Event::CREATED, entity_type: 'ProvisionDetail', sequence_number: 212, is_selectable_from_ui: true) 
    end
  end

  def down
    EventMasterRecord.where(entity_type: 'ProvisionDetail', name: Event::CREATED).map(&:destroy)
  end
end
