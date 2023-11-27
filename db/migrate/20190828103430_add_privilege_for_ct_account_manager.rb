class AddPrivilegeForCtAccountManager < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "ct_account_manager", description: "Can acts as CT Account Manager", privilege_classification: "Control Tower")
  end

  def down
  	CompanyPrivilege.find_by_name("ct_account_manager").destroy
  end
end
