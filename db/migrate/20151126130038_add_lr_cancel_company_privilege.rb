class AddLrCancelCompanyPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: "cancel_consignment", description: "Can cancel consignment") unless CompanyPrivilege.find_by_name("cancel_consignment").present?
    EventMasterRecord.create!(name: 'CANCELED', entity_type: 'Challan', sequence_number: 85, is_selectable_from_ui: false) unless EventMasterRecord.where(name: 'CANCELED').where(entity_type: 'Challan').present?
  end

  def down
    CompanyPrivilege.where(name: "cancel_consignment").map(&:destroy)
    EventMasterRecord.where(name: 'CANCELED').where(entity_type: 'Challan').map(&:destroy)
  end
end
