class AssociateServiceToPaymentCategoryCode < ActiveRecord::Migration
  def up
    cct_1 = CategoryCodeType.find_by_category("PaymentModeType")
    cct_1.update_attributes!(reference_3_desc: "Associated To Service", reference_3_type: CategoryCode::CUSTOM_DROP_DOWN+":ServiceOption:all_service_option_list") if cct_1.present?
  end

  def down
    cct = CategoryCodeType.find_by_category("Associated To Service")
    cct.destroy if cct.present?

    cct_1 = CategoryCodeType.find_by_category("PaymentModeType")
    cct_1.update_attributes!(reference_3_desc: nil, reference_3_type: nil) if cct_1.present?
  end
end
