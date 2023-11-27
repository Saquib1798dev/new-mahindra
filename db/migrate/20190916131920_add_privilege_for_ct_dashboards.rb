class AddPrivilegeForCtDashboards < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "ct_operator_v2", description: "Can acts as CT Operator (V2)", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_supervisor_v2", description: "Can acts as CT Supervisor (V2)", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_head_v2", description: "Can acts as CT Head (V2)", privilege_classification: "Control Tower")
    cp = CompanyPrivilege.where(name: "ct_account_manager").last
    if cp.present?
    	cp.update_attributes(name: "ct_account_manager_v2", description: "Can acts as CT Account Manager (V2)");
    else
      CompanyPrivilege.create(name: "ct_account_manager_v2", description: "Can acts as CT Account Manager (V2)", privilege_classification: "Control Tower")
    end
  end

  def down
    CompanyPrivilege.find_by_name("ct_operator_v2").destroy
    CompanyPrivilege.find_by_name("ct_supervisor_v2").destroy
    CompanyPrivilege.find_by_name("ct_head_v2").destroy
    CompanyPrivilege.find_by_name("ct_account_manager_v2").destroy
  end
end
