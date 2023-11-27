class AddPrivilegeForTripImport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create!(name: "create_trip", description: "Can Create Trip", privilege_classification: "File Uploads")
  end

  def down
  	CompanyPrivilege.where(name: "create_trip", description: "Can Create Trip", privilege_classification: "File Uploads").delete_all
  end
end
