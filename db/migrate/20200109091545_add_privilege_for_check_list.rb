class AddPrivilegeForCheckList < ActiveRecord::Migration
   def up
  	CompanyPrivilege.create(name: "can_manage_checklists",description: "Can Manage CheckLists", privilege_classification: "CheckLists") 
  end

  def down
  	CompanyPrivilege.find_all_by_name('can_manage_checklists').try(:destroy)
  end
end
