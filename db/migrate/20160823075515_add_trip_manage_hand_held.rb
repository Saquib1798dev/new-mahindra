class AddTripManageHandHeld < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "manage_trip_on_handheld", description: "Can Manage Trip on handheld", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name('manage_trip_on_handheld').try(:destroy)
  end
end
