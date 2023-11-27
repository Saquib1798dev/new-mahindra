class AddReferenceCreditDaysToCategoryCodePaymentTerms < ActiveRecord::Migration
  def up
    ct = CategoryCodeType.find_by_category("PaymentTerms")
    ct.update_attributes(reference_1_desc: "Credit Days" ) if ct.present?
    ct_new = CategoryCodeType.create(category: "PaymentTerms", managed_by_shipx_customer: true, reference_1_desc: "CreditDays" ) unless ct.present?
  end

  def down
    ct = CategoryCodeType.find_by_category("PaymentTerms")
    ct.update_attributes(reference_1_desc: nil ) if ct.present?
  end
end
