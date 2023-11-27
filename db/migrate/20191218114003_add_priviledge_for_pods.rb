class AddPriviledgeForPods < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_view_branch_dashboard",description: "Can view branch dashboard", privilege_classification: "Pods") 
  	CompanyPrivilege.create(name: "can_view_commercial_dashboard",description: "Can view commercial dashboard", privilege_classification: "Pods") 
  end

  def down
  	CompanyPrivilege.find_all_by_name(["can_view_branch_dashboard", "can_view_commercial_dashboard"] ).map(&:destroy)
  end

end
