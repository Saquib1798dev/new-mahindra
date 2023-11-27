class AddEventMasterRecordForClosed < ActiveRecord::Migration
  def up
    EventMasterRecord.create(name: "CLOSE", entity_type: "Quote", is_selectable_from_ui: true, sequence_number: 60) unless EventMasterRecord.where(name: 'CLOSE', entity_type: 'Quote').present?
  end

  def down  	
    EventMasterRecord.where(name: "CLOSE", entity_type: "Quote").delete_all
  end
end
