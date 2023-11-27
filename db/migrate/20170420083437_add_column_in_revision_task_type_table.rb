class AddColumnInRevisionTaskTypeTable < ActiveRecord::Migration
  def self.up
  	add_column :revision_task_types, :is_editable, :boolean, default: false
  	CompanyPrivilege.create(name:"create_task",description:"Create Task",privilege_classification:"Tasks")
  	add_column :revision_request_details, :notes, :string
    add_column :revision_request_headers, :active, :boolean, default: true
  end

  def self.down
  	remove_column :revision_task_types, :is_editable
    CompanyPrivilege.delete_all("name = 'create_task' and privilege_classification = 'Tasks'")
  	remove_column :revision_request_details, :notes
    remove_column :revision_request_headers, :active
  end
end
