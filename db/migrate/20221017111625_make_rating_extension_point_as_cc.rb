class MakeRatingExtensionPointAsCc < ActiveRecord::Migration
  def up
    exts_cc = CategoryCode.where(name: "rating_extended_properties", category: "Extension Point")
    CategoryCode.create(name: "rating_extended_properties", category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper, service_provider") unless exts_cc.present?
  end

  def down
    CategoryCode.where(name: "rating_extended_properties", category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper, service_provider").map(&:destroy)
  end
end
