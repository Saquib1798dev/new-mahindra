class CreateCompanyRelations < ActiveRecord::Migration
  def self.up
    create_table :company_relations do |t|
      t.integer :first_company_id
      t.integer :second_company_id

      t.timestamps
    end
  end

  def self.down
    drop_table :company_relations
  end
end
