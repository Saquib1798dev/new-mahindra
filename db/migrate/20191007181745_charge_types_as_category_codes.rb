class ChargeTypesAsCategoryCodes < ActiveRecord::Migration
  def up
    CategoryCodeType.create!(category:"ChargeType", managed_by_shipx_customer: false, reference_1_desc: "Penalty?", reference_2_desc: "Tax?", reference_3_desc: "Seqeunce") if CategoryCodeType.find_by_category("ChargeType").blank?
    sequence = 0
    AdditionalCharges::ALL_CHARGE_COMPONENTS.map do |cc|
      charge_type = cc[:description].to_s
      next if charge_type.blank?
      next if CategoryCode.where(name: charge_type, category: 'ChargeType').present?
      CategoryCode.create!(name: charge_type, 
                           category: 'ChargeType',
                           description: cc[:display].presence || charge_type.humanize,
                           reference_1: cc[:penalty].present? ? "Y" : "N",
                           reference_2: RatingRule::TAXES.include?(charge_type) ? "Y" : "N",
                           reference_3: "%05d" % sequence)

      sequence += 10
    end
  end

  def down
    CategoryCode.where(category: 'ChargeType').destroy_all
    CategoryCodeType.where(category: 'ChargeType').destroy_all
  end
end
