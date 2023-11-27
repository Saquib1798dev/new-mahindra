class AddReferencesToCreditDebitCategoryCode < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("CreditDebitNoteReasonCode")
    cct.update_attributes!(reference_2_type: CategoryCode::BOOLEAN_VALUES, reference_3_desc: "Is Transport Orders Required?", reference_3_type: CategoryCode::BOOLEAN_VALUES, reference_4_desc: "Allow More than original Invoice", reference_4_type: CategoryCode::BOOLEAN_VALUES) if cct.present?
    
    cc = CategoryCode.find_by_name_and_category("Damage", "CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "Yes", reference_4: "Yes") if cc.present?

    cc = CategoryCode.find_by_name_and_category("Shortage" ,"CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "Yes", reference_4: "Yes") if cc.present?

    cc = CategoryCode.find_by_name_and_category("Delayed Delivery" ,"CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "No", reference_4: "No") if cc.present?
 
    cc = CategoryCode.find_by_name_and_category("Damaged Delivery" , "CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "NO", reference_4: "No") if cc.present?

    cc = CategoryCode.find_by_name_and_category("Wrong Invoice Submitted" , "CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "Yes", reference_4: "Yes") if cc.present?

    cc = CategoryCode.find_by_name_and_category("Damage In-Transit" , "CreditDebitNoteReasonCode")
    cc.update_attributes!(reference_3: "Yes", reference_4: "Yes") if cc.present?

  end

  def down
    cct = CategoryCodeType.find_by_category("CreditDebitNoteReasonCode")
    cct.update_attributes!(reference_3_desc: nil, reference_4_desc: nil) if cct.present?
  end
end
