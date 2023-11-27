class CreateControlTowerPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "ct_settings", description: "Can access CT settings", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_operator", description: "Can acts as CT Operator", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_supervisor", description: "Can acts as CT Supervisor", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_head", description: "Can acts as CT Head", privilege_classification: "Control Tower")
    CompanyPrivilege.create(name: "ct_reports", description: "Can access CT Reports", privilege_classification: "Control Tower")
  end

  def down
    CompanyPrivilege.find_by_name("ct_settings").destroy
    CompanyPrivilege.find_by_name("ct_operator").destroy
    CompanyPrivilege.find_by_name("ct_supervisor").destroy
    CompanyPrivilege.find_by_name("ct_head").destroy
    CompanyPrivilege.find_by_name("ct_reports").destroy
  end
end
