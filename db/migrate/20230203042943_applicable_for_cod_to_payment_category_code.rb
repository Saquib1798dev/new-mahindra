class ApplicableForCodToPaymentCategoryCode < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.where(category: "PaymentModeType").where(reference_4_desc: [nil, ""]).first
    cct_1.update_attributes!(reference_4_desc: "Applicable for COD", reference_4_type: "BooleanValues") if cct_1.present?

    CategoryCode.where(category: cct_1.category).
                 where(reference_1: ['Cash', 'Cheque', 'Card', 'DD']).
                 where(reference_2: ["Receipt","Both"]).
                 where(reference_4: [nil, ""]).
                 update_all(reference_4: "Yes") if cct_1.present?
  end

  def down
    cct_1 = CategoryCodeType.where(category: "PaymentModeType").where(reference_4_desc: "Applicable for COD").first
    cct_1.update_attributes!(reference_4_desc: nil, reference_4_type: nil) if cct_1.present?

    CategoryCode.where(category: cct_1.category).
                 where(reference_1: ['Cash', 'Cheque', 'Card', 'DD']).
                 where(reference_2: ["Receipt","Both"]).
                 where(reference_4: "Yes").
                 update_all(reference_4: nil) if cct_1.present?
  end
end
