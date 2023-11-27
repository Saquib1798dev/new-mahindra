class AddEventMasterRecordForPicked < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "PICKED", entity_type: "Lr", is_selectable_from_ui: false)
  end

  def down  	
    EventMasterRecord.where(name: "PICKED", entity_type: "Lr").delete_all
  end
end
