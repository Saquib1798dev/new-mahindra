class AddPrivilegeToEditBranch < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Edit Pickup/Delivery Branch' , name: 'edit_pickup_delivery_branch', privilege_classification: 'Consignments')
  end

  def down
    CompanyPrivilege.where(name: 'edit_pickup_delivery_branch', privilege_classification: 'Consignments').map(&:destroy)
  end
end
