class AddIsPrimaryCustomerToCompanyRelationships < ActiveRecord::Migration
  def self.up
    add_column :company_relations, :is_primary_customer, :boolean
  end

  def self.down
    remove_column :company_relations, :is_primary_customer
  end
end
