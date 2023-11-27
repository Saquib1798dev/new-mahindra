class AddContractIdInResponses < ActiveRecord::Migration
  def self.up
    add_column :responses, :contract_id, :integer
    add_column :responses, :rating_rule_id, :integer
  end

  def self.down
    remove_column :responses, :contract_id
    remove_column :responses, :rating_rule_id
  end
end
