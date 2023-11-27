class AddEmrForPod < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "INTIAL", entity_type: "POD", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "RECEIVED", entity_type: "POD", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "IN_TRANSIT", entity_type: "POD", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "RECEIVED_BY_COMMERCIAL", entity_type: "POD", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "CLOSED", entity_type: "POD", is_selectable_from_ui: false)
  end

  def down
  end
end
