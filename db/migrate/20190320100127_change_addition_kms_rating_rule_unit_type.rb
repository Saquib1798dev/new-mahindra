class ChangeAdditionKmsRatingRuleUnitType < ActiveRecord::Migration
  def up
  	RatingRule.where(charge_type: TransportOrder::ADDITIONAL_KMS_CHARGE[:description], unit: KMS).update_all(unit: ADDITIONAL_KMS)
  end

  def down
  	RatingRule.where(charge_type: TransportOrder::ADDITIONAL_KMS_CHARGE[:description], unit: ADDITIONAL_KMS).update_all(unit: KMS)
  end
end
