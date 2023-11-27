class AddCreateEventToInternalOrder < ActiveRecord::Migration
 def up
	EventMasterRecord.create(name: Event::CREATED, entity_type: "InternalOrder", is_selectable_from_ui: true) unless EventMasterRecord.where(name: Event::CREATED, entity_type: "InternalOrder").present?
 end

 def down
 	EventMasterRecord.where(name: Event::CREATED, entity_type: "InternalOrder").delete_all
 end
end

