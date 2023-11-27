class AllowFloatValuesForCertainSupplementaryServiceItemUnit < ActiveRecord::Migration
   def up
    cct = CategoryCodeType.find_by_category("SupplementaryServiceUnitType")
    cct.update_attributes!(reference_1_desc: "Float Type?") if cct.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("SupplementaryServiceUnitType")
    cct.update_attributes!(reference_1_desc: nil) if cct.present?
  end
end
