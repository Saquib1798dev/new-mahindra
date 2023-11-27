class AddEventMasterRecordForTaskGeneralEvent < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "GENERAL", entity_type: "Ct::Task") unless EventMasterRecord.create(name: "GENERAL", entity_type: "Ct::Task").present?
  end

  def down
    EventMasterRecord.where(name: "GENERAL", entity_type: "Ct::Task").map(&:delete) if EventMasterRecord.create(name: "GENERAL", entity_type: "Ct::Task").present?
  end
end
