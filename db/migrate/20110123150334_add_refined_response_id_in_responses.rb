class AddRefinedResponseIdInResponses < ActiveRecord::Migration
  def self.up
    add_column :responses, :refined_response_id, :integer
    add_index  :responses, :refined_response_id
  end

  def self.down
    remove_index  :responses, :refined_response_id
    remove_column :responses, :refined_response_id
  end
end
