class AddPrivilegeForUserToSeeListOfTripsAndroidApp < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_manage_trip_list",description: "Can Manage Trip List", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("can_manage_trip_list").present?
    
  end

  def down
    CompanyPrivilege.find_all_by_name(["can_manage_trip_list"] ).map(&:destroy)
  end
end
