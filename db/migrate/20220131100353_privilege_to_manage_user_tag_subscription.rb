class PrivilegeToManageUserTagSubscription < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(:name => "can_manage_user_tags_subscription", :description => "Can Manage User Tags Subscription", privilege_classification: "Settings")
    CompanyPrivilege.create(:name => "can_manage_user_tags_subscription", :description => "Can Manage User Tags Subscription", privilege_classification: "Settings") unless cp.present?
  end

  def down
    CompanyPrivilege.where(:name => "can_manage_user_tags_subscription", :description => "Can Manage User Tags Subscription", privilege_classification: "Settings").delete_all
  end
end
