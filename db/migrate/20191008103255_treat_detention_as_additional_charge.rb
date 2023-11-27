class TreatDetentionAsAdditionalCharge < ActiveRecord::Migration
  def up
    _detention = CategoryCode.where(name: 'detention_charge', category: 'ChargeType').last
    _detention.update_attributes!(reference_4: "#{_detention.reference_4}|#{RatingRule::RATING_TAG_LR}") if _detention.present? && !_detention.reference_4.to_s.include?(RatingRule::RATING_TAG_LR)
  end

  def down
  end
end
