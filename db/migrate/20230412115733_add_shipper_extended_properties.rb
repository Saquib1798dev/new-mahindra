class AddShipperExtendedProperties < ActiveRecord::Migration
  def up
   exts_cc = CategoryCode.where(name: "shipper_extended_properties", category: "Extension Point")
   CategoryCode.create(name: "shipper_extended_properties", category: "Extension Point", reference_1: "Property Extension", reference_2: "company") unless exts_cc.present?
  end
 
  def down
   CategoryCode.where(name: "shipper_extended_properties", category: "Extension Point", reference_1: "Property Extension", reference_2: "company").map(&:destroy)
  end
end
