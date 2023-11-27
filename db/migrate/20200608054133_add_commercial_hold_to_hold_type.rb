class AddCommercialHoldToHoldType < ActiveRecord::Migration
  def up
    ht = HoldType.where(hold_type: "Commercial Hold", entity_type: "Branch")
    HoldType.create(hold_type: "Commercial Hold", entity_type: "Branch", description: "hold") unless ht.present?
  end

  def down
    HoldType.where(hold_type: "Commercial Hold", entity_type: "Branch").map(&:destroy)
  end
end
