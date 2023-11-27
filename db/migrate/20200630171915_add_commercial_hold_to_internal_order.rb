class AddCommercialHoldToInternalOrder < ActiveRecord::Migration
  def up
    ht = HoldType.where(hold_type: "Commercial Hold", entity_type: "InternalOrder")
    HoldType.create(hold_type: "Commercial Hold", entity_type: "InternalOrder", description: "hold") unless ht.present?
  end

  def down
    HoldType.where(hold_type: "Commercial Hold", entity_type: "InternalOrder").map(&:destroy)
  end
end
