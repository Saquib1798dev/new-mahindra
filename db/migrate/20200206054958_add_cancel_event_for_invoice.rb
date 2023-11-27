class AddCancelEventForInvoice < ActiveRecord::Migration
  def up
  	ce = EventMasterRecord.where(name: "CANCELED", entity_type: "Invoice")
  	EventMasterRecord.create(name: "CANCELED", entity_type: "Invoice", is_selectable_from_ui: false) unless ce.present?
  end

  def down
  	ce = EventMasterRecord.where(name: "CANCELED", entity_type: "Invoice")
  	EventMasterRecord.where(name: "CANCELED", entity_type: "Invoice").delete_all if ce.present?
  end
end
