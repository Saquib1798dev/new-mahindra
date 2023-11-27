class AddEventMasterRecordForManifestUnload < ActiveRecord::Migration
  def up
		EventMasterRecord.create(name: "UNLOADED", entity_type: "Lr", is_selectable_from_ui: false)
  end

  def down
		EventMasterRecord.create(name: "UNLOADED", entity_type: "Lr").try(:delete)
  end
end
