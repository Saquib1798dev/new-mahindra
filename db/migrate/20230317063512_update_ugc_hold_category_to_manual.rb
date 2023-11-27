class UpdateUgcHoldCategoryToManual < ActiveRecord::Migration
  def up
    ugc_category = CategoryCode.where(name: ConsignmentHold::UGC_HOLD, category: "Hold", reference_1: 'No').last
    ugc_category.update_attributes(reference_1: 'Yes') if ugc_category.present?
  end

  def down
    ugc_category = CategoryCode.where(name: ConsignmentHold::UGC_HOLD, category: "Hold", reference_1: 'Yes').last
    ugc_category.update_attributes(reference_1: 'No') if ugc_category.present?
  end
end
