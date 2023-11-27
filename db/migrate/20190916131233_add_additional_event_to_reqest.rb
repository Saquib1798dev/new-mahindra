class AddAdditionalEventToReqest < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "VESSEL_ARRIVED", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 61) unless EventMasterRecord.where(name: "VESSEL_ARRIVED", entity_type: "Quote").present?
    EventMasterRecord.create(name: "STUFFING_COMPLETED", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 62) unless EventMasterRecord.where(name: "STUFFING_COMPLETED", entity_type: "Quote").present?
    EventMasterRecord.create(name: "FINAL_BAYAN_RECEIVED", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 63) unless EventMasterRecord.where(name: "FINAL_BAYAN_RECEIVED", entity_type: "Quote").present?
    EventMasterRecord.create(name: "CRN_SENT_TO_VENDOR", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 64) unless EventMasterRecord.where(name: "CRN_SENT_TO_VENDOR", entity_type: "Quote").present?
    EventMasterRecord.create(name: "CUSTOMS_FILE_SUBMITTED", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 65) unless EventMasterRecord.where(name: "CUSTOMS_FILE_SUBMITTED", entity_type: "Quote").present?
  end

  def down
  	["VESSEL_ARRIVED", "STUFFING_COMPLETED", "FINAL_BAYAN_RECEIVED", "CRN_SENT_TO_VENDOR", "CUSTOMS_FILE_SUBMITTED"].each do |cc|
    	  re = EventMasterRecord.where(name: cc, entity_type: "Quote")
    	  re.delete_all	 if re.present?
      end
  end
end
