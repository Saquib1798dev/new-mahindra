class AddRejectEventMasterRecordForShipper < ActiveRecord::Migration
  def up
  	EventMasterRecord.create!(name: "REJECTED", entity_type:"Shipper") if EventMasterRecord.where(name: "REJECTED", entity_type:"Shipper").blank?
  end

  def down
  	EventMasterRecord.where(name: "REJECTED", entity_type:"Shipper").map(&:destroy)
  end
end
