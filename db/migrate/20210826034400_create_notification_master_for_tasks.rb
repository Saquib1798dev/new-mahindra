class CreateNotificationMasterForTasks < ActiveRecord::Migration
   def up
    EventMasterRecord.create(name: "APPROVAL_TASK_CREATED", entity_type: "Ct::Task", is_selectable_from_ui: false)
    nmr = NotificationMasterRecord.create(name: "ApprovalTask.Created", category: "ApprovalTask", sequence_number: 73)
    EventMasterRecord.where(name: "APPROVAL_TASK_CREATED", entity_type: "Ct::Task").all.map{|emo| emo.update_attribute(:notification_master_record_id, nmr.id)}

  end

  def down
    NotificationMasterRecord.where(name: "ApprovalTask.Created").delete_all
    EventMasterRecord.where(name: "APPROVAL_TASK_CREATED", entity_type: "Ct::Task").all.map{|emo| emo.update_attribute(:notification_master_record_id, nil)}
    EventMasterRecord.where(name: "APPROVAL_TASK_CREATED", entity_type: "Ct::Task").delete_all
  end
end
