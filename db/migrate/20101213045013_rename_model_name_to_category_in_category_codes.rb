class RenameModelNameToCategoryInCategoryCodes < ActiveRecord::Migration
  def self.up
    rename_column :category_codes, :model_name, :category
    add_index    :category_codes, :category
  end

  def self.down
    remove_index :category_codes, :category
    rename_column :category_codes, :category, :model_name
  end
end
