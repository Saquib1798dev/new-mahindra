class AddEventMasterRecordForDock < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "Docked", entity_type: "Manifest", is_selectable_from_ui: false)
  end

  def down
    EventMasterRecord.where(name: "Docked", entity_type: "Manifest").delete_all
  end
end
