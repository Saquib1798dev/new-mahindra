class AddRosteringPrivilege < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "ct_manage_rostering", description: "Can manage CT Rostering", privilege_classification: "Control Tower")
  	add_index  :ct_rosterings, [:operator_assignment_id, :scheduled_on]
  end

  def down
  	CompanyPrivilege.find_by_name("ct_manage_rostering").destroy
  	remove_index  :ct_rosterings, [:operator_assignment_id, :scheduled_on]
  end
end
