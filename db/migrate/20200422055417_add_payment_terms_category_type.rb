class AddPaymentTermsCategoryType < ActiveRecord::Migration
  def up
    CategoryCodeType.create(:category=>"PaymentTerms", :managed_by_shipx_customer => true) if CategoryCodeType.find_by_category("PaymentTerms").blank?
  end
  
  def down
    CategoryCodeType.where(:category=>"PaymentTerms", :managed_by_shipx_customer => true).map(&:destroy)
  end
end
