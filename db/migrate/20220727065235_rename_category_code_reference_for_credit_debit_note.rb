class RenameCategoryCodeReferenceForCreditDebitNote < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("CreditDebitNoteReasonCode")
    cct.update_attributes!(reference_4_desc: "Allow more than LR/Trip/Challan charges", reference_2_desc: "Is original invoice mandatory?") if cct.present?
  end

  def down
  end
end
