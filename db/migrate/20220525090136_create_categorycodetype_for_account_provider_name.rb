class CreateCategorycodetypeForAccountProviderName < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.find_by_category("Account Provider Name")
    cct_1 = CategoryCodeType.create(category: "Account Provider Name", managed_by_shipx_customer: true ) unless cct_1.present?

    cct_2 = CategoryCodeType.find_by_category("Account Provider Code")
    cct_2 = CategoryCodeType.create(category: "Account Provider Code", managed_by_shipx_customer: true, reference_1_desc: "Account Provider Name", reference_1_type: CategoryCode::TYPE_CATEGORY, reference_2_desc: "Account Provider Desc") unless cct_2.present?
  end

  def down
    CategoryCodeType.where(category: ["Account Provider Name", "Account Provider Code"]).delete_all
  end
end
