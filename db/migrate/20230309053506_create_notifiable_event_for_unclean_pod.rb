class CreateNotifiableEventForUncleanPod < ActiveRecord::Migration
  
  def up
    pod_nmr = NotificationMasterRecord.where(name: 'Pod.UncleanPod').first
    pod_nmr = NotificationMasterRecord.create!(name: 'Pod.UncleanPod', category: 'Pod', sequence_number: 197) if pod_nmr.blank?
    pod_emr = EventMasterRecord.where(name: Event::UNCLEAN_POD, entity_type: 'Pod').first
    EventMasterRecord.create!(name: Event::UNCLEAN_POD, entity_type: 'Pod', is_selectable_from_ui: false, notification_master_record_id: pod_nmr&.id) unless pod_emr.present?
    pod_emr.update_attributes(notification_master_record_id: pod_nmr&.id) if pod_emr.present?
  end

  def down
    pod_emr = EventMasterRecord.where(name: Event::UNCLEAN_POD, entity_type: 'Pod').first
    pod_emr.update_attributes(notification_master_record_id: nil) if pod_emr.present?
    NotificationMasterRecord.where(name: 'Pod.UncleanPod').delete_all
    EventMasterRecord.where(name: Event::UNCLEAN_POD).map(&:destroy)
  end
end
