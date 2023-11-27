class AddProductCategoryIdInProducts < ActiveRecord::Migration
  def self.up
    add_column :products,     :product_category_id, :integer
    add_column :rating_rules, :product_category_id, :integer
  end

  def self.down
    remove_column :products,     :product_category_id
    remove_column :rating_rules, :product_category_id
  end
end
