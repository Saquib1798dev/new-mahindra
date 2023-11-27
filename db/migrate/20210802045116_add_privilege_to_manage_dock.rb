class AddPrivilegeToManageDock < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(:name => "manage_docks", :description => "Can Manage Docks", privilege_classification: "Dock")
    CompanyPrivilege.create(:name => "manage_docks", :description => "Can Manage Docks", privilege_classification: "Dock") unless cp.present?
  end

  def down
    CompanyPrivilege.find_by_name("manage_docks").try(:destroy)
  end
end
