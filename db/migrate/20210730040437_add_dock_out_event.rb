class AddDockOutEvent < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: "DOCK_OUT", entity_type: "Manifest", is_selectable_from_ui: false) unless EventMasterRecord.where(name: "DOCK_OUT", entity_type: "Manifest", is_selectable_from_ui: false).present?
  end

  def down
    evnt = EventMasterRecord.where(name: "DOCK_OUT", entity_type: "Manifest", is_selectable_from_ui: false)
    evnt.map(&:destroy)
  end
end
