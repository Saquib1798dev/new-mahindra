class AddDockAssignmentCanceledEvent < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: "DOCK_ASSIGNMENT_CANCELED", entity_type: "Manifest", is_selectable_from_ui: false) unless EventMasterRecord.where(name: "DOCK_ASSIGNMENT_CANCELED", entity_type: "Manifest", is_selectable_from_ui: false).present?
  end

  def down
    evnt = EventMasterRecord.where(name: "DOCK_ASSIGNMENT_CANCELED", entity_type: "Manifest", is_selectable_from_ui: false)
    evnt.map(&:destroy)
  end
end
