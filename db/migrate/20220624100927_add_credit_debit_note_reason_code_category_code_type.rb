class AddCreditDebitNoteReasonCodeCategoryCodeType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category: "Cr/Db Note Applicable To", managed_by_shipx_customer: false) if CategoryCodeType.find_by_category("Cr/Db Note Applicable To").blank? 

    CategoryCodeType.create(category: "CreditDebitNoteReasonCode",managed_by_shipx_customer: true, reference_1_desc: "Cr/Db Note Applicable To", reference_1_type: CategoryCode::CategoryCode::TYPE_CATEGORY, reference_2_desc: "Is Invoice Mandatory?")  if CategoryCodeType.find_by_category("CreditDebitNoteReasonCode").blank?

    CategoryCode.create(name: 'Customer CreditNote', category: 'Cr/Db Note Applicable To') if CategoryCode.where(name: 'Customer CreditNote', category: 'Cr/Db Note Applicable To').blank?
    CategoryCode.create(name: 'Vendor DebitNote', category: 'Cr/Db Note Applicable To') if CategoryCode.where(name: 'Vendor DebitNote', category: 'Cr/Db Note Applicable To').blank?
    CategoryCode.create(name: 'All Notes', category: 'Cr/Db Note Applicable To')if CategoryCode.where(name: 'All Notes', category: 'Cr/Db Note Applicable To').blank?

    CategoryCode.create(name: "Damage" ,category: "CreditDebitNoteReasonCode", reference_1: "All Notes", reference_2: "Yes") if CategoryCode.where(name: "Damage",category: "CreditDebitNoteReasonCode").blank?
    CategoryCode.create(name: "Shortage" ,category: "CreditDebitNoteReasonCode", reference_1: "All Notes", reference_2: "Yes") if CategoryCode.where(name: "Shortage",category: "CreditDebitNoteReasonCode").blank?
    CategoryCode.create(name: "Delayed Delivery" ,category: "CreditDebitNoteReasonCode", reference_1: "All Notes", reference_2: "Yes") if CategoryCode.where(name: "Delayed Delivery",category: "CreditDebitNoteReasonCode").blank?
    CategoryCode.create(name: "Damaged Delivery" ,category: "CreditDebitNoteReasonCode", reference_1: "All Notes", reference_2: "Yes") if CategoryCode.where(name: "Damaged Delivery",category: "CreditDebitNoteReasonCode").blank?
    CategoryCode.create(name: "Wrong Invoice Submitted" ,category: "CreditDebitNoteReasonCode", reference_1: "Vendor DebitNote", reference_2: "No") if CategoryCode.where(name: "Wrong Invoice Submitted",category: "CreditDebitNoteReasonCode").blank?
    CategoryCode.create(name: "Damage In-Transit" ,category: "CreditDebitNoteReasonCode", reference_1: "Vendor DebitNote", reference_2: "No") if CategoryCode.where(name: "Damage In-Transit",category: "CreditDebitNoteReasonCode").blank?
  end

  def down
    CategoryCodeType.where(category: "Cr/Db Note Applicable To").last.destroy if CategoryCodeType.find_by_category("Cr/Db Note Applicable To").present? 

    CategoryCodeType.where(category: "CreditDebitNoteReasonCode").last.destroy  if CategoryCodeType.find_by_category("CreditDebitNoteReasonCode").present?

    CategoryCode.where(name: 'Customer CreditNote', category: 'Cr/Db Note Applicable To').last.destroy if CategoryCode.where(name: 'Customer CreditNote', category: 'Cr/Db Note Applicable To').present?
    CategoryCode.where(name: 'Vendor DebitNote', category: 'Cr/Db Note Applicable To').last.destroy if CategoryCode.where(name: 'Vendor DebitNote', category: 'Cr/Db Note Applicable To').present?
    CategoryCode.where(name: 'All Notes', category: 'Cr/Db Note Applicable To').last.destroy if CategoryCode.where(name: 'All Notes', category: 'Cr/Db Note Applicable To').present?

    CategoryCode.where(name: "Damage" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Damage",category: "CreditDebitNoteReasonCode").present?
    CategoryCode.where(name: "Shortage" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Shortage",category: "CreditDebitNoteReasonCode").present?
    CategoryCode.where(name: "Delayed Delivery" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Delayed Delivery",category: "CreditDebitNoteReasonCode").present?
    CategoryCode.where(name: "Damaged Delivery" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Damaged Delivery",category: "CreditDebitNoteReasonCode").present?
    CategoryCode.where(name: "Wrong Invoice Submitted" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Wrong Invoice Submitted",category: "CreditDebitNoteReasonCode").present?
    CategoryCode.where(name: "Damage In-Transit" ,category: "CreditDebitNoteReasonCode").last.destroy if CategoryCode.where(name: "Damage In-Transit",category: "CreditDebitNoteReasonCode").present?
  end
end
