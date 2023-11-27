class AddUpdateEventMaster < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: Event::UPDATED, entity_type: 'Lr') if EventMasterRecord.find_by_entity_type_and_name('Lr', Event::UPDATED).blank?
    EventMasterRecord.create(name: Event::UPDATED, entity_type: 'Manifest') if EventMasterRecord.find_by_entity_type_and_name('Manifest', Event::UPDATED).blank?
  end

  def down
    EventMasterRecord.find_by_entity_type_and_name('Lr', Event::UPDATED).destroy
    EventMasterRecord.find_by_entity_type_and_name('Manifest', Event::UPDATED).destroy
  end
end
