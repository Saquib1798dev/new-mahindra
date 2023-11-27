class AddReferenceTypeToCategoryCodeTypes < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.where(category: "ReferenceType")

    CategoryCodeType.create(category: "ReferenceType", managed_by_shipx_customer: true) unless cct.present?
  end

  def end
  CategoryCodeType.where(category: "ReferenceType", managed_by_shipx_customer: true).map(&:destroy)
  end
end
