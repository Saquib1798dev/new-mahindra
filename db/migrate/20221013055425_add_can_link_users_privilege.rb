class AddCanLinkUsersPrivilege < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(:name => "can_link_users", :description => "Can Link Users", privilege_classification: "Settings")
    CompanyPrivilege.create(:name => "can_link_users", :description => "Can Link Users", privilege_classification: "Settings") unless cp.present?
  end

  def down
    CompanyPrivilege.where(:name => "can_link_users", :description => "Can Link Users", privilege_classification: "Settings").delete_all
  end
end
