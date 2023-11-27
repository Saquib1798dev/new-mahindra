class PrivilegeToManageCustomPrivilege < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "manage_custom_privileges", description: "Can Manage Custom Privileges", privilege_classification: "Settings")
  end

  def down
     CompanyPrivilege.where(name: "manage_custom_privileges", description: "Can Manage Custom Privileges", privilege_classification: "Settings").map(&:destroy)
  end
end
