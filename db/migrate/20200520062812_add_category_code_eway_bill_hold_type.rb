class AddCategoryCodeEwayBillHoldType < ActiveRecord::Migration
  def up
    cct = CategoryCode.where(name: ConsignmentHold::EWAY_VALIDATION_HOLD, category: "Hold")
    CategoryCode.create(name: ConsignmentHold::EWAY_VALIDATION_HOLD, category: "Hold") unless cct.present?
  end

  def down
    CategoryCode.where(name: ConsignmentHold::EWAY_VALIDATION_HOLD, category: "Hold").map(&:destroy)
  end
end
