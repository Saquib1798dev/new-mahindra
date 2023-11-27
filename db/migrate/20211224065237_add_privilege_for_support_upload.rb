class AddPrivilegeForSupportUpload < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_access_support_utility",description: "Can Access Support Utility")
  end

  def down
    CompanyPrivilege.find_by_name("can_access_support_utility").try(:destroy)
  end
end
