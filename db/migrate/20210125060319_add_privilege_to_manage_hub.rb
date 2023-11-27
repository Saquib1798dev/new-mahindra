class AddPrivilegeToManageHub < ActiveRecord::Migration
   def up
   	cp = CompanyPrivilege.where(name: 'manage_hubs',description: 'Can Manage Hubs', privilege_classification: 'Settings')
  	CompanyPrivilege.create(name: 'manage_hubs',description: 'Can Manage Hubs', privilege_classification: 'Settings') unless cp.present?
  end

  def down
  	CompanyPrivilege.find_by_name('manage_hubs').try(:destroy)
  end
end
