class AddEventMasterRecordForDocumentTypeEntities < ActiveRecord::Migration
  def up
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "Driver", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Driver").present?
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "Vehicle", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Vehicle").present?
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "ProposalRequestHeader", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "ProposalRequestHeader").present?
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "TemplateMaster", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "TemplateMaster").present?
  	EventMasterRecord.create(name: Event::GENERAL, entity_type: "Invoice", is_selectable_from_ui: false) unless EventMasterRecord.where(name: Event::GENERAL, entity_type: "Invoice").present?

  end

  def down
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "Driver").map(&:destroy)
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "Vehicle").map(&:destroy)
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "ProposalRequestHeader").map(&:destroy)
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "TemplateMaster").map(&:destroy)
  	EventMasterRecord.where(name: Event::GENERAL, entity_type: "Invoice").map(&:destroy)

  end
end
