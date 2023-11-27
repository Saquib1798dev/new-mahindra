class AddColumnInRrhAndRrt < ActiveRecord::Migration
  def self.up
  	add_column :revision_request_headers, :approver_notes, :string
  	add_column :revision_request_headers, :requester_notes, :string
  	add_column :revision_task_types, :is_default, :boolean, default: false
    change_column :revision_request_details, :current_value, :string
    change_column :revision_request_details, :requested_value, :string
    
  end

  def self.down
  	remove_column :revision_request_headers, :approver_notes
  	remove_column :revision_request_headers, :requester_notes
  	remove_column :revision_task_types, :is_default
  end
end
