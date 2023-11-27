class AddEventMasterRecordForInvoiceSubmit < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: "SUBMIT", entity_type: "Invoice", is_selectable_from_ui: false)
  end

  def down
  	EventMasterRecord.where(name: "SUBMIT", entity_type: "Invoice").delete_all
  end
end
