class AddDeliveryRefType2ToCategoryCodes < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("DeliveryReferenceType2")
    CategoryCodeType.create(category: "DeliveryReferenceType2", managed_by_shipx_customer: true)
  end

  def down
    CategoryCodeType.where(category: "DeliveryReferenceType2", managed_by_shipx_customer: true).map(&:destroy)
  end
end
