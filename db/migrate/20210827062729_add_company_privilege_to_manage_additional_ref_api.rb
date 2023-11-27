class AddCompanyPrivilegeToManageAdditionalRefApi < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "execute_additional_ref_manage_apis",description: "Can Execute Additional Ref Manage APIs", privilege_classification: "Integration") unless CompanyPrivilege.find_by_name("execute_additional_ref_manage_apis").present?
  end

  def down
   CompanyPrivilege.find_all_by_name(["execute_additional_ref_manage_apis"] ).map(&:destroy)
  end
end
