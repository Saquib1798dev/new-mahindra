class AddHoldEventsForSso < ActiveRecord::Migration
  def up
    if EventMasterRecord.where(name: "HOLD", entity_type: "SupplementaryServiceOrder").blank?
      EventMasterRecord.create(name: "HOLD", entity_type: "SupplementaryServiceOrder", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SupplementaryServiceOrder").blank?
      EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "SupplementaryServiceOrder", is_selectable_from_ui: false)
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "SupplementaryServiceOrder").blank?
      EventMasterRecord.create(name: "REJECTED", entity_type: "SupplementaryServiceOrder", is_selectable_from_ui: false)
    end
  end

  def down
    if EventMasterRecord.where(name: "HOLD", entity_type: "SupplementaryServiceOrder").present?
       EventMasterRecord.where(name: "HOLD", entity_type: "SupplementaryServiceOrder").delete_all
    end
    if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SupplementaryServiceOrder").present?
       EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SupplementaryServiceOrder").delete_all
    end
    if EventMasterRecord.where(name: "REJECTED", entity_type: "SupplementaryServiceOrder").present?
       EventMasterRecord.where(name: "REJECTED", entity_type: "SupplementaryServiceOrder").delete_all
    end
  end
end
