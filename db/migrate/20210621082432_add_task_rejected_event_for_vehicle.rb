class AddTaskRejectedEventForVehicle < ActiveRecord::Migration
   def up
      if EventMasterRecord.where(name: "REJECTED", entity_type: "SubscribedVehicle").blank?
        EventMasterRecord.create(name: "REJECTED", entity_type: "SubscribedVehicle", is_selectable_from_ui: false)
      end
  end

  def down
      if EventMasterRecord.where(name: "REJECTED", entity_type: "SubscribedVehicle").present?
        EventMasterRecord.where(name: "REJECTED", entity_type: "SubscribedVehicle").delete_all
      end
    end
end
