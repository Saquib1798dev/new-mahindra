class AddLocationGstinToCategoryCodeType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(category: "LocationGSTIN")
    CategoryCodeType.create(category: "LocationGSTIN", reference_1_desc: "GSTIN", reference_2_desc: "State", managed_by_shipx_customer: false) unless cct.present?
  end

  def down
    CategoryCodeType.where(category: "LocationGSTIN").map(&:destroy)
  end
end
