class AddEventMasterRecord < ActiveRecord::Migration
  def up
    ["Shipper","ServiceProvider","Contract","Facility"].each { |entity_type|
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).blank?
        EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: entity_type, is_selectable_from_ui: false, notification_master_record_id: nil)
      end
    }
  end

  def down
    ["Shipper","ServiceProvider","Contract","Facility"].each { |entity_type|
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).present?
        EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: entity_type).delete_all
      end
    }
  end
end
