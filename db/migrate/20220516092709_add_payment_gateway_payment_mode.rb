class AddPaymentGatewayPaymentMode < ActiveRecord::Migration
  def up
    # Intentionally not added SystemPaymentMode. Should work
    cc = CategoryCode.where(name: "PaymentGateway",  category: "PaymentModeType", company_id: nil)
    CategoryCode.create(name: "PaymentGateway",  category: "PaymentModeType", reference_1: "PaymentGateway", reference_2: "Receipt") unless cc.present?
  end

  def down
    cc = CategoryCode.where(name: "PaymentGateway",  category: "PaymentModeType", company_id: nil)
    cc.destroy_all if cc.present?
  end
end
