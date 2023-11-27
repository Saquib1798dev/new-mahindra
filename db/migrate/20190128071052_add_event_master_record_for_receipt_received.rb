class AddEventMasterRecordForReceiptReceived < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "RECEIVED_BY_CONSIGNEE", entity_type: "Lr", is_selectable_from_ui: true)
  end

  def down
    EventMasterRecord.where(name: "RECEIVED_BY_CONSIGNEE", entity_type: "Lr", is_selectable_from_ui: true).map(&:destroy)
  end
end
