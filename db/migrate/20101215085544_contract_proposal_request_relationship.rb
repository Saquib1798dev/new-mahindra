class ContractProposalRequestRelationship < ActiveRecord::Migration
  def self.up
    remove_column :contracts , :response_id
    add_column :contracts , :request_id , :integer 
    add_column :rating_rules , :response_id , :integer 
  end

  def self.down
    remove_column :contracts , :request_id 
    remove_column :rating_rules , :response_id
    add_column :contracts , :response_id , :integer
  end
end
