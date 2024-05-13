class AddManyToManyRelationBetCompanyAndCompanyGroup < ActiveRecord::Migration
  def self.up
    create_table :company_group_companies do |t|
      t.references :company
      t.references :company_group
      t.integer   :parent_id
      t.timestamps
    end
  end

  def self.down
    drop_table :company_group_companies
  end

end