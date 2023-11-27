class MakePaymentTypeAsCategoryCode < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("PaymentModeType")

    cct_1 = CategoryCodeType.find_by_category("System Payment Mode")
    CategoryCodeType.create(category: "System Payment Mode", managed_by_shipx_customer: false) unless cct_1.present?
    cct_2 = CategoryCodeType.find_by_category("Payment Mode Applicable To")
    CategoryCodeType.create(category: "Payment Mode Applicable To", managed_by_shipx_customer: false) unless cct_2.present?

    CategoryCodeType.create(category: "PaymentModeType", managed_by_shipx_customer: true, reference_1_desc: "System Payment Mode",reference_1_type: CategoryCode::TYPE_CATEGORY, reference_2_desc: "Payment Mode Applicable To", reference_2_type: CategoryCode::CategoryCode::TYPE_CATEGORY) unless cct.present?
   
    CategoryCode.create(name: 'Cash', category: 'System Payment Mode')
    CategoryCode.create(name: 'Card', category: 'System Payment Mode')
    CategoryCode.create(name: 'Cheque', category: 'System Payment Mode')
    CategoryCode.create(name: 'DD', category: 'System Payment Mode')
    CategoryCode.create(name: 'Fuel Card', category: 'System Payment Mode')
    CategoryCode.create(name: 'NEFT', category: 'System Payment Mode')
    CategoryCode.create(name: 'Wallet', category: 'System Payment Mode')

    CategoryCode.create(name: 'Receipt', category: 'Payment Mode Applicable To')
    CategoryCode.create(name: 'Payment', category: 'Payment Mode Applicable To')
    CategoryCode.create(name: 'Both', category: 'Payment Mode Applicable To')

    ["Cash", "Card", "Cheque", "DD", "Fuel Card", "NEFT", "Wallet"].each do |spm|
      cc = CategoryCode.where(name: spm, category: "PaymentModeType", reference_1: spm, reference_2: "Both")
      CategoryCode.create(name: spm, category: "PaymentModeType", reference_1: spm, reference_2: "Both") unless cc.present?
    end
  end

  def down
    cct = CategoryCodeType.find_by_category("PaymentModeType")
    cct.destroy if cct.present?
    cct_1 = CategoryCodeType.find_by_category("System Payment Mode")
    cct_1.destroy if cct_1.present?
    cct_2 = CategoryCodeType.find_by_category("Payment Mode Applicable To")
    cct_2.destroy if cct_2.present?
  end
end
