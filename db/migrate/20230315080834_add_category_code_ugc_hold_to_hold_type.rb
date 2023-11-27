class AddCategoryCodeUgcHoldToHoldType < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category('Hold')
    cct.update_attributes(reference_1_desc: "Is Selectable From UI", reference_1_type: CategoryCode::BOOLEAN_VALUES) if cct.present?
    CategoryCode.where(category: "Hold").update_all(reference_1: 'Yes') if cct.present?
    ugc_category = CategoryCode.where(name: ConsignmentHold::UGC_HOLD, category: "Hold", reference_1: 'No')
    CategoryCode.create(name: ConsignmentHold::UGC_HOLD, category: "Hold", reference_1: 'No') unless ugc_category.present?
  end

  def down
    cct = CategoryCodeType.find_by_category('Hold')
    cct.update_attributes(reference_1_desc: nil, reference_1_type: nil) if cct.present?
    CategoryCode.where(category: "Hold").update_all(reference_1: nil) if cct.present?
    CategoryCode.where(name: ConsignmentHold::UGC_HOLD, category: "Hold").map(&:destroy)
  end
end
