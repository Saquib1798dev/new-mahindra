class CreateRevisionEvents < ActiveRecord::Migration
  def up
    EventMasterRecord.create!(name: "CHARGE_REVISION", entity_type: 'RevisionRequestHeader', is_selectable_from_ui: false) unless EventMasterRecord.where(name: "CHARGE_REVISION", entity_type: 'RevisionRequestHeader').present?
    EventMasterRecord.create!(name: "WEIGHT_REVISION", entity_type: 'RevisionRequestHeader', is_selectable_from_ui: false) unless EventMasterRecord.where(name: "WEIGHT_REVISION", entity_type: 'RevisionRequestHeader').present?
    EventMasterRecord.create!(name: "CONTRACT_CHARGE_REVISION", entity_type: 'RevisionRequestHeader', is_selectable_from_ui: false) unless EventMasterRecord.where(name: "CONTRACT_CHARGE_REVISION", entity_type: 'RevisionRequestHeader').present?
    EventMasterRecord.create!(name: "CONSIGNMENT_SERVICE_PROVIDER_REVISION", entity_type: 'RevisionRequestHeader', is_selectable_from_ui: false) unless EventMasterRecord.where(name: "CONSIGNMENT_SERVICE_PROVIDER_REVISION", entity_type: 'RevisionRequestHeader').present?
  end

  def down
    EventMasterRecord.where(name: "CHARGE_REVISION", entity_type: 'RevisionRequestHeader').map(&:destroy)
    EventMasterRecord.where(name: "WEIGHT_REVISION", entity_type: 'RevisionRequestHeader').map(&:destroy)
    EventMasterRecord.where(name: "CONTRACT_CHARGE_REVISION", entity_type: 'RevisionRequestHeader').map(&:destroy)
    EventMasterRecord.where(name: "CONSIGNMENT_SERVICE_PROVIDER_REVISION", entity_type: 'RevisionRequestHeader').map(&:destroy)
  end
end
