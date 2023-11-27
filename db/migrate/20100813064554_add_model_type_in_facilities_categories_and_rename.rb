class AddModelTypeInFacilitiesCategoriesAndRename < ActiveRecord::Migration
  def self.up
    rename_table :facility_categories, :category_codes
    add_column   :category_codes, :model_name, :string, :limit => 40
    add_column   :facilities, :facility_category_id, :integer
  end

  def self.down
    remove_column :facilities, :facility_category_id
    remove_column :category_codes, :model_name
    rename_table  :category_codes, :facility_categories
  end
end
