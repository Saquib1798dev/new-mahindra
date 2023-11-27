class AddGeneralEventMasterRecordForSubscribedVehicle < ActiveRecord::Migration
  def up
    emr = EventMasterRecord.where(name: "GENERAL", entity_type: "SubscribedVehicle").first
    EventMasterRecord.create!(name: "GENERAL", entity_type: "SubscribedVehicle") if emr.blank?
  end

  def down
    EventMasterRecord.where(name: "GENERAL", entity_type: "SubscribedVehicle").map(&:destroy)
  end
end
