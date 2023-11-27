class AddGeneralEventToFacility < ActiveRecord::Migration
  def up
    emr = EventMasterRecord.where(entity_type: 'Facility', name: 'GENERAL').last 
    EventMasterRecord.create!(entity_type: 'Facility', name: 'GENERAL', sequence_number: 999, is_selectable_from_ui: false, notification_master_record_id: nil) if emr.blank?
  end
end
