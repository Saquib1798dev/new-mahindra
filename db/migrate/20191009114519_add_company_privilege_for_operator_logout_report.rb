class AddCompanyPrivilegeForOperatorLogoutReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "ct_operator_logout_report",description: "Can execute a CT Operator Logout Report", privilege_classification: "Reports")
  end

  def down
	CompanyPrivilege.find_by_name("ct_operator_logout_report").try(:destroy)
  end
end
