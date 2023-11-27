class RenameProductCategoriesTableToProducts < ActiveRecord::Migration
  def self.up
    rename_table :product_categories, :products
  end

  def self.down
    # rename_table :products, :product_categories
  end
end
