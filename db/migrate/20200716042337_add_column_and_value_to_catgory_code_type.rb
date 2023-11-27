class AddColumnAndValueToCatgoryCodeType < ActiveRecord::Migration
  def up
  	 add_column(:category_code_types, :reference_4_type, :string) unless column_exists?(:category_code_types, :reference_4_type)
  	 add_column(:category_code_types, :reference_5_type, :string) unless column_exists?(:category_code_types, :reference_5_type)
  end

  def down
  	 remove_column(:category_code_types, :reference_4_type) if column_exists?(:category_code_types, :reference_4_type)
  	 remove_column(:category_code_types, :reference_5_type) if column_exists?(:category_code_types, :reference_5_type)
  end
end
