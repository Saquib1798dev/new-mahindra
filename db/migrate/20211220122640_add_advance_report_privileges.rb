class AddAdvanceReportPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_view_advanced_report",description: "Can view Advanced Reports", privilege_classification: "Reports")
    CompanyPrivilege.create(name: "can_add_or_edit_advanced_report",description: "Can add or edit Advanced Reports", privilege_classification: "Reports")
  end

  def down
    CompanyPrivilege.find_by_name("can_view_advanced_report").destroy
    CompanyPrivilege.find_by_name("can_add_or_edit_advanced_report").destroy
  end
end
