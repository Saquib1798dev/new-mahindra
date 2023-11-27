class CategoryCodeAdditionalRef < ActiveRecord::Migration
  def up
    unless table_exists?(:category_code_company_refs)
      create_table :category_code_company_refs do |t|
        t.references :category_code
        t.references :company
        t.text   :data, limit: 1.megabyte - 1
        t.userstamps
        t.timestamps
      end
    end
    add_index :category_code_company_refs, [:company_id, :category_code_id],  name: "idx_company_category_code_id" unless index_exists? :additional_refs, [:company_id, :category_code_id], name: "idx_company_category_code_id"
  end

  def down
    drop_table :category_code_company_refs if table_exists?(:category_code_company_refs)
  end
end
