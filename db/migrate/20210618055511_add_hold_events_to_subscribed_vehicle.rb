class AddHoldEventsToSubscribedVehicle < ActiveRecord::Migration
   def up
      if EventMasterRecord.where(name: "HOLD", entity_type: "SubscribedVehicle").blank?
        EventMasterRecord.create(name: "HOLD", entity_type: "SubscribedVehicle", is_selectable_from_ui: false)
      end
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SubscribedVehicle").blank?
        EventMasterRecord.create(name: "RELEASED_FROM_HOLD", entity_type: "SubscribedVehicle", is_selectable_from_ui: false)
      end
      if EventMasterRecord.where(name: "CREATED", entity_type: "SubscribedVehicle").blank?
        EventMasterRecord.create(name: "CREATED", entity_type: "SubscribedVehicle", is_selectable_from_ui: false)
      end
  end

  def down
      if EventMasterRecord.where(name: "HOLD", entity_type: "SubscribedVehicle").present?
        EventMasterRecord.where(name: "HOLD", entity_type: "SubscribedVehicle").delete_all
      end
      if EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SubscribedVehicle").present?
        EventMasterRecord.where(name: "RELEASED_FROM_HOLD", entity_type: "SubscribedVehicle").delete_all
      end
      if EventMasterRecord.where(name: "CREATED", entity_type: "SubscribedVehicle").present?
        EventMasterRecord.where(name: "CREATED", entity_type: "SubscribedVehicle").delete_all
      end
    end
end
