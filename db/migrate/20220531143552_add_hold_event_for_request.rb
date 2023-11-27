class AddHoldEventForRequest < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "HOLD", entity_type: "Quote", is_selectable_from_ui: false) if EventMasterRecord.where(name: "HOLD", entity_type: "Quote").blank?
    EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "Quote", is_selectable_from_ui: false) if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Quote").blank?
    EventMasterRecord.create(name: "REJECTED", entity_type: "Quote", is_selectable_from_ui: false) if EventMasterRecord.where(name: "REJECTED", entity_type: "Quote").blank?
  end

  def down
    EventMasterRecord.where(name: "HOLD", entity_type: "Quote").delete_all if EventMasterRecord.where(name: "HOLD", entity_type: "Quote").present?
    EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Quote").delete_all if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Quote").present?
    EventMasterRecord.where(name: "REJECTED", entity_type: "Quote").delete_all if EventMasterRecord.where(name: "REJECTED", entity_type: "Quote").present?
  end
end
