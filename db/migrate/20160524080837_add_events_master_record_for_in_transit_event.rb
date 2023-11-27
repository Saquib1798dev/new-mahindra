class AddEventsMasterRecordForInTransitEvent < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "IN_TRANSIT", entity_type: "Lr", is_selectable_from_ui: true, sequence_number: 300)
  end

  def down
    EventMasterRecord.where(name: "IN_TRANSIT", entity_type: "Lr").delete_all
  end
end
