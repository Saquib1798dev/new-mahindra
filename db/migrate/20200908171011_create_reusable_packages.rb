class CreateReusablePackages < ActiveRecord::Migration
  def up
    unless table_exists?(:reusable_packages)
      create_table :reusable_packages do |t|
        t.string :label
        t.integer :company_id
        t.integer :product_id
        t.string :company_role

        t.timestamps
        t.userstamps
      end
      add_index :reusable_packages, :company_id
      add_index :reusable_packages, :product_id
    end
  end

  def down
    drop_table :reusable_packages if table_exists?(:reusable_packages)
  end
end
