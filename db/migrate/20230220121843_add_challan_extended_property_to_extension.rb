class AddChallanExtendedPropertyToExtension < ActiveRecord::Migration
  def up
    Extension.where(extension_point: 'challan_extended_properties').update_all(extension_point_type: 'Property Extension')
    CategoryCode.create(name: 'challan_extended_properties', category: "Extension Point", reference_1: "Property Extension", reference_2: "shipper, vendor")
  end
end
