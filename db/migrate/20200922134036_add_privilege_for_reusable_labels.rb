class AddPrivilegeForReusableLabels < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Manage Reusable Labels' , name: 'manage_reusable_packages', privilege_classification: 'Settings')
  end

  def down
    CompanyPrivilege.where(name: 'manage_reusable_packages', privilege_classification: 'Settings').map(&:destroy)
  end
end
