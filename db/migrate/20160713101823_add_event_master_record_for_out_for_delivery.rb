class AddEventMasterRecordForOutForDelivery < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "OUT_FOR_DELIVERY", entity_type: "Lr", is_selectable_from_ui: false)
  end

  def down
    EventMasterRecord.where(name: "OUT_FOR_DELIVERY", entity_type: "Lr").delete_all
  end
end
