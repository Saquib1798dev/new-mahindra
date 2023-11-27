class AddingNewColumnForRequestType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_6_desc: "ConsignmentType", reference_6_type: CategoryCode::TYPE_CATEGORY) if cct.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("RequestType")
    cct.update_attributes!(reference_6_desc: nil, reference_6_type: nil) if cct.present?
  end
end
