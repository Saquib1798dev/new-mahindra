class AddNotificationRecordForResponseSentEvent < ActiveRecord::Migration
  def up
    notif_record = NotificationMasterRecord.create(name: "RFPLane.Sent",
                                                   category: "Response",
                                                   sequence_number: 120)
    event_record = EventMasterRecord.create(name: "SENT",
                                            entity_type: "ProposalResponse",
                                            sequence_number: 250,
                                            is_selectable_from_ui: false,
                                            notification_master_record_id: notif_record.id)
  end

  def down
    NotificationMasterRecord.where(name: "RFPLane.Sent",
                                   category: "Response",
                                   sequence_number: 120).delete_all
    EventMasterRecord.where(name: "SENT",
                            entity_type: "Response",
                            sequence_number: 250).delete_all
  end
end
