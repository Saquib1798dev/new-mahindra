class AddRequestTypeReferencesCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_3_desc: "PickUp Request Only") if cct.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_3_desc: nil) if cct.present?
  end
end
