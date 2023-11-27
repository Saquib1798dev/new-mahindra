class CanManageWarehouse < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "manage_warehouse", description: "Can Manage Warehouse", privilege_classification: "Warehouse")
  end

  def down
    CompanyPrivilege.where(name: "manage_warehouse", privilege_classification: "Warehouse").map(&:destroy)
  end
end
