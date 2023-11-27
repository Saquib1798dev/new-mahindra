class CreateCompanyRelationships < ActiveRecord::Migration
  def self.up
    create_table :company_relationships do |t|
      t.column :vendor_id,          :integer
      t.column :customer_id,        :integer
      t.column :is_primary_customer, :boolean, :default => false
      t.timestamps
      t.userstamps
    end
    CompanyRelation.all.each do |company_relation|
      CompanyRelationship.create(:customer_id => company_relation.first_company_id, :vendor_id => company_relation.second_company_id, :is_primary_customer => company_relation.is_primary_customer)
    end
  end

  def self.down
    drop_table :company_relationships
  end
end
