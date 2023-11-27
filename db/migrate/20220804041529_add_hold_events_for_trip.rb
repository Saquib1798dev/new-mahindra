class AddHoldEventsForTrip < ActiveRecord::Migration
  def up
    if EventMasterRecord.where(name: "HOLD", entity_type: "Manifest").blank?
      EventMasterRecord.create(name: "HOLD", entity_type: "Manifest", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Manifest").blank?
      EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "Manifest", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "Manifest").blank?
      EventMasterRecord.create(name: "REJECTED", entity_type: "Manifest", is_selectable_from_ui: false)
    end
  end

  def down
    if EventMasterRecord.where(name: "HOLD", entity_type: "Manifest").present?
       EventMasterRecord.where(name: "HOLD", entity_type: "Manifest").delete_all
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Manifest").present?
       EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "Manifest").delete_all
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "Manifest").present?
       EventMasterRecord.where(name: "REJECTED", entity_type: "Manifest").delete_all
    end
  end
end
