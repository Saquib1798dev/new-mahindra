class CreateOperationalEventMasterRecord < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "OPERATIONAL", entity_type: "Lr", is_selectable_from_ui: true)
  	EventMasterRecord.create(name: "OPERATIONAL", entity_type: "Manifest", is_selectable_from_ui: true)
  	EventMasterRecord.create(name: "OPERATIONAL", entity_type: "Challan", is_selectable_from_ui: true)
  end

  def down
  	EventMasterRecord.where(name: "OPERATIONAL", entity_type: "Lr").map(&:destroy)
  	EventMasterRecord.where(name: "OPERATIONAL", entity_type: "Manifest").map(&:destroy)
  	EventMasterRecord.where(name: "OPERATIONAL", entity_type: "Challan").map(&:destroy)
  end
end
