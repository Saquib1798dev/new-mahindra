class AddMobileViewPrivilegeToBrowser < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "can_view_mobile_functionality", description: "Can View Mobile Functionality", privilege_classification: "Others")
  end

  def down
  	CompanyPrivilege.find_by_name('can_view_mobile_functionality').try(:destroy)
  end
end
