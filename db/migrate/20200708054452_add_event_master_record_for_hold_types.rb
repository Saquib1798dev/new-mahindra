class AddEventMasterRecordForHoldTypes < ActiveRecord::Migration
  def up
    ["Customer","Vendor","Vehicle","Consignment","Invoice","Request","Branch","Contract","Trip","InternalOrder"].each do |entity_type|
      if EventMasterRecord.where(name: "HOLD", entity_type: entity_type).blank?
        EventMasterRecord.create(name: "HOLD", entity_type: entity_type, is_selectable_from_ui: false)
      end
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).blank?
        EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: entity_type, is_selectable_from_ui: false)
      end
    end
  end

  def down
    ["Customer","Vendor","Vehicle","Consignment","Invoice","Request","Branch","Contract","Trip","InternalOrder"].each do |entity_type|
      if EventMasterRecord.where(name: "HOLD", entity_type: entity_type).present?
        EventMasterRecord.where(name: "HOLD", entity_type: entity_type).delete_all
      end
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).present?
        EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).delete_all
      end
    end
  end
end
