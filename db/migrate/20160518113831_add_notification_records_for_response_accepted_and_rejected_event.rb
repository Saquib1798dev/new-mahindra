class AddNotificationRecordsForResponseAcceptedAndRejectedEvent < ActiveRecord::Migration
  def up
    notif_record1 = NotificationMasterRecord.create(name: "RFPLane.Accepted",
                                                    category: "Response",
                                                    sequence_number: 122)
    event_record1 = EventMasterRecord.create(name: "ACCEPTED",
                                             entity_type: "ProposalResponse",
                                             sequence_number: 252,
                                             is_selectable_from_ui: false,
                                             notification_master_record_id: notif_record1.id)

    notif_record2 = NotificationMasterRecord.create(name: "RFPLane.Rejected",
                                                    category: "Response",
                                                    sequence_number: 124)
    event_record2 = EventMasterRecord.create(name: "REJECTED",
                                             entity_type: "ProposalResponse",
                                             sequence_number: 254,
                                             is_selectable_from_ui: false,
                                             notification_master_record_id: notif_record2.id)
  end

  def down
    NotificationMasterRecord.where(name: "RFPLane.Accepted",
                                   category: "Response",
                                   sequence_number: 122).delete_all
    EventMasterRecord.where(name: "ACCEPTED",
                            entity_type: "Response",
                            sequence_number: 252).delete_all

    NotificationMasterRecord.where(name: "RFPLane.Rejected",
                                   category: "Response",
                                   sequence_number: 124).delete_all
    EventMasterRecord.where(name: "REJECTED",
                            entity_type: "Response",
                            sequence_number: 254).delete_all
  end
end
