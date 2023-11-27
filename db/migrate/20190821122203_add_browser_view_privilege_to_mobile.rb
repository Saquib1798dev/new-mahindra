class AddBrowserViewPrivilegeToMobile < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_view_browser_functionality", description: "Can View Browser Functionality", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name('can_view_browser_functionality').try(:destroy)
  end
end
