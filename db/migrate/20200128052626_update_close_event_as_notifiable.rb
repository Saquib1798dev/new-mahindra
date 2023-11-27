class UpdateCloseEventAsNotifiable < ActiveRecord::Migration
  def up
  	ne = NotificationMasterRecord.where(name: "Manifest.Closed").first
  	event = EventMasterRecord.where(name: Event::CLOSED, entity_type: "Manifest", notification_master_record_id: nil).first
  	event.update_attributes!(notification_master_record_id: ne.id) if ne.present? && event.present?
  end

  def down
  	event = EventMasterRecord.where(name: Event::CLOSED, entity_type: "Manifest").first
  	event.update_attributes!(notification_master_record_id: nil, is_selectable_from_ui: false) if  event.present?
  end
end
