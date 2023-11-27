class AddGeneralEventInternalOrder < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "InternalOrder", is_selectable_from_ui: true) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "InternalOrder").present?
  end

  def down
  	ventMasterRecord.where(name: Event::GENERAL, entity_type: "InternalOrder").delete_all
  end
end
