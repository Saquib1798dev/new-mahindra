class AddEventAndNotificationRecordForLrOutForPickup < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.create(name: "Consignment.OutForPickup", category: "Request", sequence_number: 55)
  	EventMasterRecord.create(name: "OUT_FOR_PICKUP", entity_type: "Lr", is_selectable_from_ui: false, notification_master_record_id: nmr.id, sequence_number: 15)
  	add_column :transport_order_extensions, :pickup_attempt_reason_code_id, :integer
  	nmr = NotificationMasterRecord.create(name: "Consignment.PickupAttempt", category: "Request", sequence_number: 56)
  	EventMasterRecord.create(name: "PICKUP_ATTEMPT", entity_type: "Lr", is_selectable_from_ui: false, notification_master_record_id: nmr.id, sequence_number: 16)
  end

  def down
  	NotificationMasterRecord.where(name: "Consignment.OutForPickup").delete_all
    EventMasterRecord.where(name: "OUT_FOR_PICKUP", entity_type: "Lr").delete_all
    remove_column :transport_order_extensions, :pickup_attempt_reason_code_id
  	NotificationMasterRecord.where(name: "Consignment.PickupAttempt").delete_all
    EventMasterRecord.where(name: "PICKUP_ATTEMPT", entity_type: "Lr").delete_all
  end
end
