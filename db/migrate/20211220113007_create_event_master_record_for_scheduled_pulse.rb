class CreateEventMasterRecordForScheduledPulse < ActiveRecord::Migration
  def up
    emr = EventMasterRecord.where(name: Event::GENERAL, entity_type: "ScheduledPulse")
    EventMasterRecord.create(name: Event::GENERAL, entity_type: "ScheduledPulse") if emr.blank?
  end

  def down
    EventMasterRecord.find_by_entity_type_and_name('ScheduledPulse', Event::UPDATED).try(:destroy)
  end
end
