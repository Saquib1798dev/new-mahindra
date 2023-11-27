class AddPrivilegeAddConsignmentDispatchedChallan < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_create_consignments_dispatched_challan', description: 'Can Create Consignments On Dispatched Challan', privilege_classification: 'Manifests')
  end

  def down
    CompanyPrivilege.where(name: 'can_create_consignments_dispatched_challan').map(&:destroy)
  end
end
