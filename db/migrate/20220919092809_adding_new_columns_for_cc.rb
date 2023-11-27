class AddingNewColumnsForCc < ActiveRecord::Migration
  def up
    add_column :category_codes, :reference_6, :string, :limit => 255  unless column_exists?(:category_codes, :reference_6)
    add_column :category_codes, :reference_7, :string, :limit => 255  unless column_exists?(:category_codes, :reference_7)
    add_column :category_code_types, :reference_6_type, :string unless column_exists?(:category_code_types, :reference_6_type)
  	add_column :category_code_types, :reference_7_type, :string unless column_exists?(:category_code_types, :reference_7_type)
    add_column :category_code_types, :reference_6_desc, :string, :limit => 50  unless column_exists?(:category_code_types, :reference_6_desc)
    add_column :category_code_types, :reference_7_desc, :string, :limit => 50  unless column_exists?(:category_code_types, :reference_7_desc)
  end

  def down
    remove_column :category_codes, :reference_6 if column_exists?(:category_codes, :reference_6)
    remove_column :category_codes, :reference_7 if column_exists?(:category_codes, :reference_7)
    remove_column :category_code_types, :reference_6_type if column_exists?(:category_code_types, :reference_6_type)
  	remove_column :category_code_types, :reference_7_type if column_exists?(:category_code_types, :reference_7_type)
    remove_column :category_code_types, :reference_6_desc if column_exists?(:category_code_types, :reference_6_desc)
    remove_column :category_code_types, :reference_7_desc if column_exists?(:category_code_types, :reference_7_desc)
  end
      
end
