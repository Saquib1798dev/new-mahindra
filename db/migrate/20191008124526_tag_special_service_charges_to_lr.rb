class TagSpecialServiceChargesToLr < ActiveRecord::Migration
  def up
    ["to_pay_charge", "dacc_charge", "cod_charge"].map do |charge_type|
      _charge = CategoryCode.where(name: charge_type, category: 'ChargeType').last
      _charge.update_attributes!(reference_4: "#{_charge.reference_4}|#{RatingRule::RATING_TAG_LR}") if _charge.present? && !_charge.reference_4.to_s.include?(RatingRule::RATING_TAG_LR)
    end
  end

  def down
  end
end
