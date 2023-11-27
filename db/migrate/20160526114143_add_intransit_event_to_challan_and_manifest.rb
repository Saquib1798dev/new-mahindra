class AddIntransitEventToChallanAndManifest < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: "IN_TRANSIT", entity_type: "Challan", is_selectable_from_ui: true, sequence_number: 120) unless EventMasterRecord.where(name: "IN_TRANSIT", entity_type: "Challan").present?
    EventMasterRecord.create!(name: "IN_TRANSIT", entity_type: "Manifest", is_selectable_from_ui: true, sequence_number: 120) unless EventMasterRecord.where(name: "IN_TRANSIT", entity_type: "Manifest").present?
  end

  def down
    EventMasterRecord.where(name: "IN_TRANSIT", entity_type: "Challan").delete_all
    EventMasterRecord.where(name: "IN_TRANSIT", entity_type: "Manifest").delete_all
  end
end
