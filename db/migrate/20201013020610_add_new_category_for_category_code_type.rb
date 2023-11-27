class AddNewCategoryForCategoryCodeType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "ActivityGroup", managed_by_shipx_customer: false) unless CategoryCodeType.find_by_category("ActivityGroup").present?
    CategoryCodeType.create(category: "Activity", managed_by_shipx_customer: true, reference_1_desc: "ActivityGroup", reference_2_desc: "Sequence", reference_1_type: CategoryCode::TYPE_CATEGORY) unless CategoryCodeType.find_by_category("Activity").present?
  end

  def down
    CategoryCodeType.find_by_category("ActivityGroup").destroy if CategoryCodeType.find_by_category("ActivityGroup").present?
    CategoryCodeType.find_by_category(category: "Activity").destroy if CategoryCodeType.find_by_category("Activity").present?
  end
end
