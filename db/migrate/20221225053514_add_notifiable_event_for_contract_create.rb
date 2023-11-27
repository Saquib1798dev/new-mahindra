class AddNotifiableEventForContractCreate < ActiveRecord::Migration
  def up
    notif_record = NotificationMasterRecord.where(name: "Contract.Created").first
    notif_record = NotificationMasterRecord.create(name: "Contract.Created",
                                                   category: "Contract",
                                                   sequence_number: 193) if notif_record.blank?
    EventMasterRecord.where(name: "CREATED", entity_type: "Contract", notification_master_record_id: nil).all.map{|emo| emo.update_attributes(notification_master_record_id: notif_record.id)} if notif_record.present?
  end

  def down
    NotificationMasterRecord.where(name: "Contract.Created").delete_all
    EventMasterRecord.where(name: "CREATED", entity_type: "Contract").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
  end
end
