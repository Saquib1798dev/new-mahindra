class AddServiceViewPrivilegeToNonManagementUser < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "manage_transportation_services", description: "Manage Transportation Services", privilege_classification: "settings")
  end

  def down
  	CompanyPrivilege.find_by_name('manage_transportation_services').try(:destroy)
  end
end
