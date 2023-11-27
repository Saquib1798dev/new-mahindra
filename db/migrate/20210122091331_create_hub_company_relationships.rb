class CreateHubCompanyRelationships < ActiveRecord::Migration
  def change
    create_table :hub_company_relationships do |t|
      t.integer :vendor_id
      t.integer :hub_company_id

      t.timestamps
    end
  end
end
