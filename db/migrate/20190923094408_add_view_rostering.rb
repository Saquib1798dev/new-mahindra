class AddViewRostering < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "ct_view_rostering", description: "Can view CT Rostering", privilege_classification: "Control Tower")
  end

  def down
  	CompanyPrivilege.find_by_name("ct_view_rostering").destroy
  end
end
