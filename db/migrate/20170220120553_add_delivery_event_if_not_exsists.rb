class AddDeliveryEventIfNotExsists < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Lr", is_selectable_from_ui: true, sequence_number: 77) if EventMasterRecord.where(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Lr").blank?
    EventMasterRecord.create(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Challan", is_selectable_from_ui: true, sequence_number: 47) if EventMasterRecord.where(name: "DELIVERY_ATTEMPT_FAILED", entity_type: "Challan").blank?
    EventMasterRecord.create(name: "DELIVERED_WITH_EXCEPTION", entity_type: "Lr", is_selectable_from_ui: true, sequence_number: 75) if EventMasterRecord.where(name: "DELIVERED_WITH_EXCEPTION", entity_type: "Lr").blank?
    EventMasterRecord.create(name: "DELIVERED_WITH_EXCEPTION", entity_type: "Challan", is_selectable_from_ui: true, sequence_number: 45) if EventMasterRecord.where(name: "DELIVERED_WITH_EXCEPTION", entity_type: "Challan").blank?
  end

  def down
    EventMasterRecord.where(name: ["DELIVERY_ATTEMPT_FAILED", "DELIVERED_WITH_EXCEPTION"], entity_type: "Lr").delete_all
    EventMasterRecord.where(name: ["DELIVERY_ATTEMPT_FAILED", "DELIVERED_WITH_EXCEPTION"], entity_type: "Challan").delete_all
  end
end
