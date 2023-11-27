class AddNewColumnInCategoryCodeType < ActiveRecord::Migration
  def up
  	 add_column(:category_code_types, :reference_1_type, :string) unless column_exists?(:category_code_types, :reference_1_type)
  	 add_column(:category_code_types, :reference_2_type, :string) unless column_exists?(:category_code_types, :reference_2_type)
  	 add_column(:category_code_types, :reference_3_type, :string) unless column_exists?(:category_code_types, :reference_3_type)
  	 cctr =CategoryCodeType.where(category: "RequestType", managed_by_shipx_customer: true).last
  	 cctr.update_attributes!(reference_1_type: "Category") if cctr.present?
  	 cctd =CategoryCodeType.where(category: "DocumentType", managed_by_shipx_customer: true).last
  	 cctd.update_attributes!(reference_1_type: "Category") if cctd.present?
  end

  def down
  	 remove_column(:category_code_types, :reference_1_type) if column_exists?(:category_code_types, :reference_1_type)
  	 remove_column(:category_code_types, :reference_2_type) if column_exists?(:category_code_types, :reference_2_type)
  	 remove_column(:category_code_types, :reference_3_type) if column_exists?(:category_code_types, :reference_3_type)
  end
end
