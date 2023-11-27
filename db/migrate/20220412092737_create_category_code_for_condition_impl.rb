class CreateCategoryCodeForConditionImpl < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("ConditionImplementation")
    CategoryCodeType.create(category: "ConditionImplementation", managed_by_shipx_customer: true, reference_1_desc: "Class Name", reference_2_desc: "Method Name") unless cct.present?
    cct_3 = CategoryCodeType.find_by_category("TaskActivities")
    CategoryCodeType.create(category: "TaskActivities", managed_by_shipx_customer: true) unless cct_3.present?
  end

  def down
  end
end
