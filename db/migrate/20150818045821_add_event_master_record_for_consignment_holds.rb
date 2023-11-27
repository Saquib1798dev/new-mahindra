class AddEventMasterRecordForConsignmentHolds < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "HOLD", entity_type: "Lr", is_selectable_from_ui: false)
    EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "Lr", is_selectable_from_ui: false)
  end

  def down
    EventMasterRecord.where(name: "HOLD", entity_type: "Lr").delete_all
    EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Lr").delete_all
  end
end
