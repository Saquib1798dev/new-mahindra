class AddProductCategoryToQuote < ActiveRecord::Migration
  def self.up
    add_column :quotes, :product_category, :string, :default => "default"
  end

  def self.down
    remove_column :quotes, :product_category
  end
end
