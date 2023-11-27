class AddCategoryCodeForRevisionHeaderExtendedProperty < ActiveRecord::Migration
  def up
    cc = CategoryCode.where(category: 'Extension Point', name: 'revision_request_header_extended_properties', reference_1: "Property Extension").first
    CategoryCode.create!(category: 'Extension Point', name: 'revision_request_header_extended_properties', reference_1: "Property Extension", reference_2: "shipper, service_provider, consignor, consignee") unless cc.present?
  end

  def down
    cc = CategoryCode.where(category: 'Extension Point', name: 'revision_request_header_extended_properties', reference_1: "Property Extension").first
    cc.destroy if cc.present?
  end
end
