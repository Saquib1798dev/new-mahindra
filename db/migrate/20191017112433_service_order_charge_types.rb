class ServiceOrderChargeTypes < ActiveRecord::Migration
  CHARGE_TYPES= ['storage_charge' , 'sales_commision', 'packing_charge', 'labour_charge', 'insurance_charge']
  def up
    sequence = CategoryCode.where(category: 'ChargeType').where('reference_3 < 2000').map(&:reference_3).max.to_i
    CHARGE_TYPES.each do |charge_type|
      sequence += 10
      category_code = CategoryCode.where(name: charge_type, category: 'ChargeType').first
      if category_code.present?
        category_code.reference_4 = "#{category_code.reference_4}|#{RatingRule::RATING_TAG_SO}"
        category_code.save!
      else 
        sequence += 10
        CategoryCode.create!(name: charge_type, 
                             category: 'ChargeType',
                             description: charge_type.titleize, 
                             reference_1: 'N', 
                             reference_2: 'N',
                             reference_3: "%05d" % sequence,
                             reference_4: "|#{RatingRule::RATING_TAG_SO}" )
      end
    end
  end

  def down
    CHARGE_TYPES.each do |charge_type|
      category_code = CategoryCode.where(name: charge_type, category: 'ChargeType').first
      if category_code.present? && category_code.reference_4 == "|#{RatingRule::RATING_TAG_SO}"
        category_code.destroy
      elsif category_code.present? 
        category_code.reference_4 = category_code.reference_4.gsub("|#{RatingRule::RATING_TAG_SO}", "")
        category_code.save!
      end
    end
  end
end
