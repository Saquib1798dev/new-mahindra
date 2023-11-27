class AddPutOnHoldAndRemoveFromHoldCategories < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.where(category: "PutOnHold")
    cct_2 = CategoryCodeType.where(category: "RemoveFromHold")
    CategoryCodeType.create(category: "PutOnHold", managed_by_shipx_customer: true) unless cct_1.present?
    CategoryCodeType.create(category: "RemoveFromHold", managed_by_shipx_customer: true) unless cct_2.present?
  end

  def down
    CategoryCodeType.where('category in (?)', ["PutOnHold", "RemoveFromHold"]).map(&:destroy) 
  end
end
