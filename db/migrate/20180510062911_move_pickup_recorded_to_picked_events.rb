class MovePickupRecordedToPickedEvents < ActiveRecord::Migration
  def change
  	pr_ems = EventMasterRecord.where(name: "PICKUP_RECORDED", entity_type: "Lr").last
  	pi_ems = EventMasterRecord.where(name: "PICKED", entity_type: "Lr").last
  	pr_ems.notification_master_record.update_attributes(name: "Consignment.Picked")
  	pi_ems.update_attributes(sequence_number: pr_ems.try(:sequence_number), notification_master_record_id: pr_ems.try(:notification_master_record_id))
  	EventTypesPrivilegeGroup.where(event_master_record_id: pr_ems.try(:id)).update_all(event_master_record_id: pi_ems.try(:id))
  	pr_ems.destroy
  end
end
