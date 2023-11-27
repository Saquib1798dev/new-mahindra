class MakeTaskCompletionEventAsNotifiable < ActiveRecord::Migration
  def up
    nmr = NotificationMasterRecord.where(name: 'Task.Completed').first
    nmr = NotificationMasterRecord.create!(name: 'Task.Completed', sequence_number: 181, category: 'Task') if nmr.blank?

    emr = EventMasterRecord.where(name: 'COMPLETED', entity_type: 'Ct::Task').first
     if emr.present?
       emr.update_attributes!(notification_master_record_id: nmr.try(:id))
     else
       EventMasterRecord.create!(name: 'COMPLETED', entity_type: 'Ct::Task', notification_master_record_id: nmr.try(:id))
     end

    nmr_1 = NotificationMasterRecord.where(name: 'Task.Created').first
    nmr_1 = NotificationMasterRecord.create!(name: 'Task.Created', sequence_number: 182, category: 'Task') if nmr_1.blank?

    emr_1 = EventMasterRecord.where(name: 'CREATED', entity_type: 'Ct::Task').first
     if emr_1.present?
       emr_1.update_attributes!(notification_master_record_id: nmr_1.try(:id))
     else
       EventMasterRecord.create!(name: 'CREATED', entity_type: 'Ct::Task', notification_master_record_id: nmr_1.try(:id))
     end
  end

  def down
    emr = EventMasterRecord.where(name: 'COMPLETED', entity_type: 'Ct::Task').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'Task.Completed').map(&:destroy)

    emr = EventMasterRecord.where(name: 'CREATED', entity_type: 'Ct::Task').first
    emr.update_attributes!(notification_master_record_id: nil) if emr.present?
    NotificationMasterRecord.where(name: 'Task.Created').map(&:destroy)
  end
end
