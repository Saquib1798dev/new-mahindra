class AddCloumnInRevisionRequestDetails < ActiveRecord::Migration
  def self.up
  	add_column :revision_request_details, :current_unit, :string, :limit => 25
  	add_column :revision_request_details, :requested_unit, :string, :limit => 25
  	remove_column :revision_request_headers, :entityable_type
  	add_column :revision_request_headers, :entityable_type, :string, :limit => 25
    add_column :revision_request_headers, :revision_type_id, :integer
  end

  def self.down
  	remove_column :revision_request_details, :current_unit
  	remove_column :revision_request_details, :requested_unit
    remove_column :revision_request_headers, :revision_type_id
  end
end
