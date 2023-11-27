class AddEventMasterRecordForLrReachedDestination < ActiveRecord::Migration
  def up
  	nmr = NotificationMasterRecord.create!(name: "Consignment.ReachedDestination", category: "Request", sequence_number: 135)
    EventMasterRecord.create!(name: "REACHED_DESTINATION", entity_type: "Lr", is_selectable_from_ui: true,notification_master_record_id: nmr.id)
  end

  def down
  	NotificationMasterRecord.where(name: "Consignment.ReachedDestination").delete_all
    EventMasterRecord.where(name: "REACHED_DESTINATION", entity_type: "Lr").delete_all
  end
end
