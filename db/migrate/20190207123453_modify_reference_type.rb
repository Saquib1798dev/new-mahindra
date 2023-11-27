class ModifyReferenceType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("ReferenceType")
    cct.update_attributes(category: "DeliveryReferenceType1")
  end

  def down
    cct = CategoryCodeType.find_by_category("DeliveryReferenceType1")
    cct.update_attributes(category: "ReferenceType")
  end
end
