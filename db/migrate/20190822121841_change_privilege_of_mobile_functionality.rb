class ChangePrivilegeOfMobileFunctionality < ActiveRecord::Migration
  def up
  	mobile_functionality = CompanyPrivilege.find_by_name("can_view_mobile_functionality")
  	if mobile_functionality.present?
	  	mobile_functionality.privilege_classification = nil
	  	mobile_functionality.save!
		end
  end

  def down
  	CompanyPrivilege.find_by_name('can_view_mobile_functionality').try(:destroy)
  end
end
